//
//  ANSIParser.swift
//  PsycheApp
//
//  VT100/xterm escape sequence parser (state machine)
//

import Foundation

// MARK: - Parsed Actions

/// Actions emitted by the parser
enum ParsedAction {
    /// A printable character to display
    case printable(Character)

    /// A C0 control character (BEL, BS, HT, LF, VT, FF, CR)
    case controlChar(UInt8)

    /// CSI sequence: ESC [ params intermediate finalByte
    /// params are semicolon-separated integers, intermediate is optional prefix char
    case csiDispatch(params: [Int], intermediate: Character?, finalByte: Character)

    /// ESC sequence: ESC followed by a single character
    case escDispatch(Character)

    /// OSC string: ESC ] Ps ; Pt ST
    case oscDispatch(command: Int, payload: String)
}

// MARK: - Parser State Machine

/// VT100/xterm escape sequence parser
///
/// Implements a simplified version of the DEC/ECMA state machine.
/// Feeds raw bytes and emits `ParsedAction` values via a callback.
final class ANSIParser {
    // [T-ansi-parser-bounds] Hard bounds on everything a guest can grow through
    // escape sequences. The parser runs on the main queue over raw tty bytes, so
    // a sequence like ESC[<4000 digits>m used to overflow `Int` in Release (a
    // trap, not UB) and a never-terminated OSC grew one String/Character at a
    // time without limit. Saturation/drop keeps normal sequences byte-identical:
    //   • parameter value 65535 — the classic 16-bit terminal ceiling; real
    //     cursor/erase/count parameters are tiny, and anything above is
    //     clamped instead of trapping on `* 10`;
    //   • 64 parameters — far above any legitimate CSI (SGR blocks use ~10) and
    //     bounds the dispatch array; an over-long sequence is dropped whole
    //     rather than applied with a truncated parameter list;
    //   • 1 MiB OSC payload — comfortably fits a real OSC 52 clipboard transfer
    //     while bounding the string a hostile sequence can allocate;
    //   • the OSC command number shares the parameter saturation.
    private static let maxParameterValue = 65_535
    private static let maxCSIParameters = 64
    private static let maxOSCPayloadBytes = 1_048_576

    /// Parser states
    private enum State {
        case ground
        case escape
        case escapeIntermediate
        case csiEntry
        case csiParam
        case csiIntermediate
        case oscString
        case oscParam
    }

    private var state: State = .ground

    // CSI accumulation
    private var csiParams: [Int] = []
    private var currentParam: Int = 0
    private var hasParam: Bool = false
    private var csiIntermediate: Character?
    /// [T-ansi-parser-bounds] Set once a sequence exceeds its bound; the rest
    /// of the sequence is swallowed and the dispatch is dropped.
    private var csiOverflow: Bool = false

    // OSC accumulation
    private var oscCommand: Int = 0
    private var oscPayload: String = ""
    private var oscHasCommand: Bool = false
    /// [T-ansi-parser-bounds] UTF-8 byte cost of `oscPayload`, tracked so the
    /// cap check does not walk the string per byte.
    private var oscPayloadBytes: Int = 0
    private var oscOverflow: Bool = false

    // ESC intermediate
    private var escIntermediate: Character?

    // UTF-8 decoding
    private var utf8Buffer: [UInt8] = []
    private var utf8Remaining: Int = 0

    /// Feed raw data to the parser, emitting actions via the callback
    func feed(_ data: Data, action: (ParsedAction) -> Void) {
        for byte in data {
            processByte(byte, action: action)
        }
    }

    /// Feed raw bytes to the parser
    func feed(_ bytes: [UInt8], action: (ParsedAction) -> Void) {
        for byte in bytes {
            processByte(byte, action: action)
        }
    }

    /// Reset parser state
    func reset() {
        state = .ground
        csiParams = []
        currentParam = 0
        hasParam = false
        csiIntermediate = nil
        csiOverflow = false
        oscCommand = 0
        oscPayload = ""
        oscHasCommand = false
        oscPayloadBytes = 0
        oscOverflow = false
        escIntermediate = nil
        utf8Buffer = []
        utf8Remaining = 0
    }

    // MARK: - Bounded accumulation
    // [T-ansi-parser-bounds] These helpers are the ONLY writers of the CSI /
    // OSC accumulators, so the bounds cannot be bypassed by a new state branch.

    /// Saturate instead of trapping when a long digit string would overflow.
    private func accumulateCSIParamDigit(_ byte: UInt8) {
        let digit = Int(byte - 0x30)
        if currentParam > (Self.maxParameterValue - digit) / 10 {
            currentParam = Self.maxParameterValue
        } else {
            currentParam = currentParam * 10 + digit
        }
        hasParam = true
    }

    private func accumulateOSCCommandDigit(_ byte: UInt8) {
        let digit = Int(byte - 0x30)
        if oscCommand > (Self.maxParameterValue - digit) / 10 {
            oscCommand = Self.maxParameterValue
        } else {
            oscCommand = oscCommand * 10 + digit
        }
        oscHasCommand = true
    }

    /// Append one parameter, marking the sequence over-long instead of growing
    /// the dispatch array without bound.
    private func appendCSIParam(_ value: Int) {
        guard !csiOverflow else { return }
        guard csiParams.count < Self.maxCSIParameters else {
            csiOverflow = true
            return
        }
        csiParams.append(value)
    }

    private func resetCSIAccumulation() {
        csiParams = []
        currentParam = 0
        hasParam = false
        csiIntermediate = nil
        csiOverflow = false
    }

    /// Dispatch a finished CSI sequence and return to ground. An over-long
    /// sequence is dropped whole: a truncated parameter list would silently
    /// apply the wrong SGR/cursor command.
    private func finishCSI(_ finalByte: UInt8, action: (ParsedAction) -> Void) {
        defer {
            resetCSIAccumulation()
            state = .ground
        }
        guard !csiOverflow else { return }
        if hasParam {
            guard csiParams.count < Self.maxCSIParameters else { return }
            csiParams.append(currentParam)
        }
        action(.csiDispatch(
            params: csiParams,
            intermediate: csiIntermediate,
            finalByte: Character(UnicodeScalar(finalByte))
        ))
    }

    private func resetOSCAccumulation() {
        oscCommand = 0
        oscPayload = ""
        oscHasCommand = false
        oscPayloadBytes = 0
        oscOverflow = false
    }

    /// Finish an OSC string on BEL / ESC. An over-long payload is discarded
    /// with the rest of the sequence rather than handed to the emulator.
    private func finishOSC(action: (ParsedAction) -> Void) {
        let command = oscCommand
        let payload = oscPayload
        let dropped = oscOverflow
        resetOSCAccumulation()
        state = .ground
        guard !dropped else { return }
        action(.oscDispatch(command: command, payload: payload))
    }

    // MARK: - Private

    private func processByte(_ byte: UInt8, action: (ParsedAction) -> Void) {
        // Handle UTF-8 continuation bytes in ground state
        if utf8Remaining > 0 {
            if byte & 0xC0 == 0x80 {
                utf8Buffer.append(byte)
                utf8Remaining -= 1
                if utf8Remaining == 0 {
                    if let str = String(bytes: utf8Buffer, encoding: .utf8),
                       let char = str.first {
                        action(.printable(char))
                    }
                    utf8Buffer.removeAll()
                }
                return
            } else {
                // Invalid continuation — discard and reprocess
                utf8Buffer.removeAll()
                utf8Remaining = 0
            }
        }

        switch state {
        case .ground:
            processGround(byte, action: action)
        case .escape:
            processEscape(byte, action: action)
        case .escapeIntermediate:
            processEscapeIntermediate(byte, action: action)
        case .csiEntry:
            processCSIEntry(byte, action: action)
        case .csiParam:
            processCSIParam(byte, action: action)
        case .csiIntermediate:
            processCSIIntermediate(byte, action: action)
        case .oscParam:
            processOSCParam(byte, action: action)
        case .oscString:
            processOSCString(byte, action: action)
        }
    }

    // MARK: - Ground State

    private func processGround(_ byte: UInt8, action: (ParsedAction) -> Void) {
        switch byte {
        case 0x1B: // ESC
            state = .escape
        case 0x00...0x1A, 0x1C...0x1F:
            // C0 control characters (excluding ESC=0x1B)
            action(.controlChar(byte))
        case 0x20...0x7E:
            // Printable ASCII
            action(.printable(Character(UnicodeScalar(byte))))
        case 0x7F:
            // DEL — ignore in output
            break
        case 0xC0...0xDF:
            // UTF-8 2-byte start
            utf8Buffer = [byte]
            utf8Remaining = 1
        case 0xE0...0xEF:
            // UTF-8 3-byte start
            utf8Buffer = [byte]
            utf8Remaining = 2
        case 0xF0...0xF7:
            // UTF-8 4-byte start
            utf8Buffer = [byte]
            utf8Remaining = 3
        default:
            // 0x80-0xBF or 0xF8+: invalid as start byte, ignore
            break
        }
    }

    // MARK: - Escape State

    private func processEscape(_ byte: UInt8, action: (ParsedAction) -> Void) {
        switch byte {
        case 0x5B: // [  → CSI
            resetCSIAccumulation()
            state = .csiEntry
        case 0x5D: // ]  → OSC
            resetOSCAccumulation()
            state = .oscParam
        case 0x20...0x2F: // SP to /  → intermediate
            escIntermediate = Character(UnicodeScalar(byte))
            state = .escapeIntermediate
        case 0x30...0x7E: // 0-~ → dispatch
            action(.escDispatch(Character(UnicodeScalar(byte))))
            state = .ground
        case 0x1B: // Another ESC
            // Stay in escape state (new ESC replaces old)
            break
        default:
            // Invalid — back to ground
            state = .ground
        }
    }

    // MARK: - Escape Intermediate

    private func processEscapeIntermediate(_ byte: UInt8, action: (ParsedAction) -> Void) {
        switch byte {
        case 0x20...0x2F:
            // More intermediate bytes (rare, just update)
            escIntermediate = Character(UnicodeScalar(byte))
        case 0x30...0x7E:
            // Final byte — dispatch as ESC with intermediate
            // For now we combine intermediate + final into a dispatch
            // e.g., ESC ( B = G0 charset, ESC ) 0 = G1 charset
            // We dispatch the final byte and let the emulator handle the combined sequence
            action(.escDispatch(Character(UnicodeScalar(byte))))
            state = .ground
        case 0x1B:
            state = .escape
        default:
            state = .ground
        }
    }

    // MARK: - CSI States

    private func processCSIEntry(_ byte: UInt8, action: (ParsedAction) -> Void) {
        switch byte {
        case 0x30...0x39: // 0-9
            accumulateCSIParamDigit(byte)
            state = .csiParam
        case 0x3B: // ;
            appendCSIParam(0)
            state = .csiParam
        case 0x3C...0x3F: // < = > ? — private mode indicator
            csiIntermediate = Character(UnicodeScalar(byte))
            state = .csiParam
        case 0x20...0x2F: // intermediate
            csiIntermediate = Character(UnicodeScalar(byte))
            state = .csiIntermediate
        case 0x40...0x7E: // @ to ~ — final byte with no params
            finishCSI(byte, action: action)
        case 0x1B:
            state = .escape
        default:
            state = .ground
        }
    }

    private func processCSIParam(_ byte: UInt8, action: (ParsedAction) -> Void) {
        switch byte {
        case 0x30...0x39: // 0-9
            accumulateCSIParamDigit(byte)
        case 0x3B: // ;
            appendCSIParam(hasParam ? currentParam : 0)
            currentParam = 0
            hasParam = false
        case 0x3C...0x3F: // < = > ? — should have been at entry, but handle gracefully
            if csiIntermediate == nil {
                csiIntermediate = Character(UnicodeScalar(byte))
            }
        case 0x20...0x2F: // intermediate bytes
            if hasParam {
                appendCSIParam(currentParam)
                currentParam = 0
                hasParam = false
            }
            csiIntermediate = csiIntermediate ?? Character(UnicodeScalar(byte))
            state = .csiIntermediate
        case 0x40...0x7E: // final byte
            finishCSI(byte, action: action)
        case 0x1B:
            state = .escape
        default:
            state = .ground
        }
    }

    private func processCSIIntermediate(_ byte: UInt8, action: (ParsedAction) -> Void) {
        switch byte {
        case 0x20...0x2F:
            // More intermediate bytes
            break
        case 0x40...0x7E: // final byte
            finishCSI(byte, action: action)
        case 0x1B:
            state = .escape
        default:
            state = .ground
        }
    }

    // MARK: - OSC States

    private func processOSCParam(_ byte: UInt8, action: (ParsedAction) -> Void) {
        switch byte {
        case 0x30...0x39: // 0-9
            accumulateOSCCommandDigit(byte)
        case 0x3B: // ;
            state = .oscString
        case 0x07: // BEL — string terminator
            finishOSC(action: action)
        case 0x1B: // ESC — possible ST (ESC \)
            // We handle this by peeking; for simplicity, just dispatch
            finishOSC(action: action)
            state = .escape
        default:
            state = .ground
        }
    }

    private func processOSCString(_ byte: UInt8, action: (ParsedAction) -> Void) {
        switch byte {
        case 0x07: // BEL — string terminator
            finishOSC(action: action)
        case 0x1B: // ESC — possible ST
            finishOSC(action: action)
            state = .escape
        case 0x20...0x7E, 0x80...0xFF:
            // Printable or high byte — accumulate, bounded. [T-ansi-parser-bounds]
            guard !oscOverflow else { break }
            // One UTF-8 byte for ASCII, two for the Latin-1 scalar this parser
            // produces for a high byte (Character(UnicodeScalar(byte))).
            let cost = byte < 0x80 ? 1 : 2
            guard oscPayloadBytes + cost <= Self.maxOSCPayloadBytes else {
                // Over the cap: stop building the string and swallow the rest
                // of the sequence until BEL/ESC resets the parser. Keeps the
                // byte stream in sync with the next real sequence.
                oscOverflow = true
                oscPayload = ""
                oscPayloadBytes = 0
                break
            }
            oscPayload.append(Character(UnicodeScalar(byte)))
            oscPayloadBytes += cost
        default:
            // Control chars in OSC — ignore
            break
        }
    }
}
