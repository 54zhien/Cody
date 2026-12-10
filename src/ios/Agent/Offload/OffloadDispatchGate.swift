//
//  OffloadDispatchGate.swift
//  PsycheApp
//
//  [T-offload-dispatch-gate] The authoritative permission check for native
//  offloads, evaluated where the kernel actually dispatches one.
//
//  The old check lived in the chat tool path and inspected only the first
//  token of the shell command. `ISHExecutionCoordinator` wraps every command in
//  `/bin/sh -c`-equivalent script, so `sh -c 'apple-healthkit …'`, `env …`, a
//  script, `cmd1; apple-photos`, `&&` chains, `exec` and absolute paths all ran
//  the offload without ever matching that first token.
//
//  `NativeOffloadUtils.m` now registers every handler behind a trampoline that
//  calls this class on the handler's guest thread — the same basename the
//  kernel dispatched on. The Swift tool-path check remains as an early hint
//  (so the prompt appears before the command starts), but it is not a security
//  boundary.
//
//  Blocking is intentional and follows `ScheduledOffloadBridge.onMain`: the
//  caller is an iSH guest thread, never the main thread, and it must not return
//  to the guest until the user has answered. The manager's own prompt timeout
//  (30 s) bounds the UI side; this adds a slightly longer hard stop so a wedged
//  main actor can never hang the guest forever.
//

import Foundation

@objc public final class OffloadDispatchGate: NSObject {
    private static let logger = AppLogger(category: "OffloadGate")
    private static let hardTimeout: TimeInterval = 45

    /// Returns `{ "allowed": Bool, "message": String? }`.
    /// Must be called on the offload handler's guest thread (that is where
    /// `fsContext` is meaningful); the work hops to the main actor and this
    /// thread waits.
    @objc public static func evaluate(command: String, fsContext: UInt64) -> NSDictionary {
        let caller = ISHExecutionCoordinator.callerSessionId(fsContext: fsContext)
        logger.info("[OffloadGate] command=\(command) caller=\(caller.sid?.prefix(8) ?? "nil") via=\(caller.source)")

        let semaphore = DispatchSemaphore(value: 0)
        var allowed = false
        var denialMessage: String?

        Task { @MainActor in
            let result = await OffloadPermissionManager.shared.checkPermission(
                for: command,
                sessionId: caller.sid,
                fullCommand: command
            )
            switch result {
            case .allowed:
                allowed = true
            case .denied(let message):
                denialMessage = message
            }
            semaphore.signal()
        }

        if semaphore.wait(timeout: .now() + hardTimeout) == .timedOut {
            logger.warning("[OffloadGate] timed out waiting for a decision on \(command)")
            return [
                "allowed": false,
                "message": "Permission check timed out for '\(command)'. To change permissions: [Open Permissions](psyche://settings/permissions)",
            ]
        }
        if allowed {
            return ["allowed": true]
        }
        return [
            "allowed": false,
            "message": denialMessage ?? "Permission denied: '\(command)'. To change permissions: [Open Permissions](psyche://settings/permissions)",
        ]
    }
}
