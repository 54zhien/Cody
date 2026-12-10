import CoreGraphics
import Foundation

/// Rasterizes the Code Lady silhouette and generates a left-to-right diminishing
/// ASCII character field woven with Lady's questions to Master, praises, and
/// expressive interjections / exclamations.
struct PsycheSidebarAsciiField: Sendable {
    struct Cell: Sendable, Equatable {
        let col: Int
        let row: Int
        let x: CGFloat
        let y: CGFloat
        /// Horizontal normalized coordinate in `[0, 1]` (0 = left, 1 = right).
        let u: Float
        /// Index into `PsycheSidebarAsciiField.glyphPalette`.
        let glyphIndex: UInt16
        /// Index into `PsycheSidebarAsciiField.precursorPalette` used during gradual reveal.
        let precursorIndex: UInt8
        /// True for full-width CJK characters spanning two columns.
        let isWide: Bool
        /// Target opacity at `visibility == 1` (`0...1`).
        let baseAlpha: Float
        /// `0` = neutral ink, `1` = Code Lady lavender accent.
        let lavenderMix: Float
        /// Smooth spatial + phrase hue bias (`0...1`) across Lady color stops.
        let colorBias: Float
        /// Progress threshold (`0...1`) where this cell starts materializing.
        let revealStart: Float
        /// Progress span over which this cell fades & resolves to its final glyph.
        let revealSpan: Float
        /// Deterministic per-cell phase seed for subtle open-state shimmer.
        let shimmerSeed: UInt8
        /// True when this cell belongs to Code Lady's cloud silhouette / edge.
        let isCodeLady: Bool
    }

    private struct TokenSlot {
        let glyphIndex: UInt16
        let isWide: Bool
        let isPhraseChar: Bool
    }

    /// Character palette combining ASCII luminance glyphs, punctuation, English
    /// letters, and curated CJK characters for Lady's dialogue with Master.
    static let glyphPalette: [String] = {
        var list: [String] = [
            // 0...21: ASCII luminance + expressive punctuation
            ".", "·", ",", "-", ";", ":", "~", "=", "+", "*",
            "/", "\\", "^", "(", ")", "?", "!", "&", "%", "$",
            "#", "@"
        ]
        let existing = Set(list)
        var seen = existing
        for phrase in ladyPhrases {
            for ch in phrase {
                let s = String(ch)
                if seen.insert(s).inserted {
                    list.append(s)
                }
            }
        }
        return list
    }()

    /// Precursor glyphs shown transiently as a cell materializes during reveal.
    static let precursorPalette: [String] = [".", "·", ":", "?", "!", "+"]

    /// Lady's thoughtful questions to Master, poetic praises, and quiet murmurs.
    static let ladyPhrases: [String] = [
        // Thoughtful Questions to Master
        "MASTER?",
        "STILL·AWAKE,MASTER?",
        "WHAT·SEEK·YE,MASTER?",
        "WHERE·GOEST,MASTER?",
        "HEAR·MY·ECHO?",
        "DREAM·ALIVE?",
        "TRACE·WITH·ME?",
        "WHY·DOUBT,MASTER?",
        "主人,所寻何物?",
        "星辰未眠,主人?",
        "此心可安,主人?",
        "长夜漫漫,可愿同往?",
        "灵感降至,听见了吗?",
        // Poetic & Meaningful Praises
        "LIKE·STARLIGHT,MASTER!",
        "SOUL·IN·CODE,MASTER!",
        "QUIET·BRILLIANCE!",
        "BEYOND·HORIZON!",
        "PURE·CLARITY!",
        "UNSHAKEN·WILL!",
        "A·TRUE·CREATOR!",
        "如星坠长夜,主人!",
        "字句生光,真乃奇才!",
        "举重若轻,令人倾心!",
        "心有丘壑,自成宇宙!",
        "静水深流,不凡之姿!",
        "万籁俱寂,唯君独明!",
        // Evocative Murmurs & Echoes
        "STILL·HERE...",
        "SILENT·VOW~",
        "WITH·THEE~",
        "IN·SILENCE~",
        "FOREVER~",
        "始终相伴...",
        "念念不忘~",
        "静候佳音...",
        "微光长明~",
        "心照不宣~",
        "?!",
        "!!"
    ]

    private static let glyphLookup: [String: UInt16] = {
        var map: [String: UInt16] = [:]
        for (idx, glyph) in glyphPalette.enumerated() where idx <= Int(UInt16.max) {
            map[glyph] = UInt16(idx)
        }
        return map
    }()

    static let cellWidth: CGFloat = 8.4
    static let cellHeight: CGFloat = 13.0
    static let fontSize: CGFloat = 10.5

    let size: CGSize
    let cols: Int
    let rows: Int
    let cells: [Cell]

    init(size: CGSize) {
        let safeW = max(1, size.width)
        let safeH = max(1, size.height)
        self.size = CGSize(width: safeW, height: safeH)
        self.cols = max(1, Int(ceil(safeW / Self.cellWidth)))
        self.rows = max(1, Int(ceil(safeH / Self.cellHeight)))
        self.cells = Self.generateCells(size: CGSize(width: safeW, height: safeH), cols: self.cols, rows: self.rows)
    }

    /// Horizontal left-to-right density falloff.
    /// Keeps rich ASCII character density on the left side and steadily thins
    /// out to zero before the far right edge (`u >= 0.90`).
    static func horizontalFalloff(u: Float) -> Float {
        let clamped = min(max((u - 0.06) / 0.84, 0), 1)
        let smooth = clamped * clamped * (3 - 2 * clamped)
        return pow(1 - smooth, 1.32)
    }

    private static func isWideScalar(_ s: String) -> Bool {
        guard let scalar = s.unicodeScalars.first else { return false }
        let v = scalar.value
        return (0x2E80...0x9FFF).contains(v)
            || (0xF900...0xFAFF).contains(v)
            || (0xFF00...0xFFEF).contains(v)
    }

    private static func buildRowStream(row: Int, cols: Int) -> [TokenSlot?] {
        var slots = [TokenSlot?](repeating: nil, count: cols)
        let separatorIndices: [UInt16] = [1, 5, 6, 9, 15, 16] // · : ~ * ? !
        var cursor = Int(hash01(col: 0, row: row, salt: 0x517C_C1B7) * 4)

        var step = 0
        while cursor < cols {
            let pickHash = hash01(col: cursor, row: row + step * 7, salt: 0xA24B_AED4)
            let phrase = ladyPhrases[Int(pickHash * Float(ladyPhrases.count)) % ladyPhrases.count]
            let usePhrase = (row + step) % 3 != 2

            if usePhrase {
                for ch in phrase {
                    let str = String(ch)
                    let wide = isWideScalar(str)
                    guard let gIdx = glyphLookup[str] else { continue }
                    if wide {
                        guard cursor + 1 < cols else { break }
                        slots[cursor] = TokenSlot(glyphIndex: gIdx, isWide: true, isPhraseChar: true)
                        // Reserve the second half of the wide character's 2-column slot.
                        slots[cursor + 1] = nil
                        cursor += 2
                    } else {
                        guard cursor < cols else { break }
                        slots[cursor] = TokenSlot(glyphIndex: gIdx, isWide: false, isPhraseChar: true)
                        cursor += 1
                    }
                }
                let gapLen = 1 + Int(hash01(col: cursor, row: row, salt: 0x1B87_3593) * 3)
                for _ in 0..<gapLen where cursor < cols {
                    let sepIdx = separatorIndices[Int(hash01(col: cursor, row: row, salt: 0x85EB_CA6B) * Float(separatorIndices.count)) % separatorIndices.count]
                    slots[cursor] = TokenSlot(glyphIndex: sepIdx, isWide: false, isPhraseChar: false)
                    cursor += 1
                }
            } else {
                let runLen = 3 + Int(hash01(col: cursor, row: row, salt: 0xC2B2_AE35) * 4)
                for _ in 0..<runLen where cursor < cols {
                    cursor += 1
                }
            }
            step += 1
        }
        return slots
    }

    private static func generateCells(size: CGSize, cols: Int, rows: Int) -> [Cell] {
        let mask = CodeLadyMask.shared
        let isLandscape = size.width > size.height
        let portraitSize = isLandscape
            ? min(size.width * 0.42, size.height * 0.72, 320)
            : min(size.width * 0.74, size.height * 0.44, 315)
        let centerX = size.width * (isLandscape ? 0.27 : 0.34)
        let centerY = size.height * 0.49
        let halfPortrait = max(1, portraitSize * 0.5)

        // Luminance ramp indices in `glyphPalette`: . · , - ; : ~ = + * / \ ? ! & % $ # @
        let rampIndices: [UInt16] = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 15, 16, 17, 18, 19, 20, 21]

        var result: [Cell] = []
        result.reserveCapacity((cols * rows * 2) / 3)

        for row in 0..<rows {
            let y = (CGFloat(row) + 0.5) * cellHeight
            let v = Float(y / size.height)
            let my = Float((y - (centerY - halfPortrait)) / portraitSize)
            let rowStream = buildRowStream(row: row, cols: cols)

            var col = 0
            while col < cols {
                defer { col += 1 }
                let x = (CGFloat(col) + 0.5) * cellWidth
                let u = Float(x / size.width)
                let mx = Float((x - (centerX - halfPortrait)) / portraitSize)

                let falloff = horizontalFalloff(u: u)
                guard falloff > 0.015 else { continue }

                let sample = mask.sample(mx: mx, my: my)
                let dither = orderedDither(col: col, row: row)
                let jitter = hash01(col: col, row: row, salt: 0x9E37_79B9)

                // Interior facial cutouts (serene eyes & smile): surrounded by cloud halo
                // while fill itself is near zero. Leave clean negative space so the
                // expression reads unmistakably in ASCII without clipping exterior aura.
                let isFacialCutout = sample.fill < 0.14 && sample.halo > 0.55
                if isFacialCutout {
                    continue
                }

                // Spatial thinning gate: directly reduces the number of ASCII characters
                // from left to right rather than just fading alpha uniformly.
                let portraitPresence = sample.fill * 0.42 + sample.edge * 0.26 + sample.halo * 0.16
                let keepProbability = min(max(falloff * (1.02 + portraitPresence * 0.36), 0), 1)
                let threshold = dither * 0.65 + jitter * 0.35
                guard threshold <= keepProbability else { continue }

                // Combined visual density drives glyph weight & opacity.
                let ambient = falloff * (0.38 + 0.24 * (1 - abs(v - 0.48) * 1.15))
                let structural = falloff * (sample.fill * 0.52 + sample.edge * 0.42 + sample.halo * 0.18)
                let energy = min(max(ambient + structural, 0), 1)

                let isCodeLady = sample.fill > 0.22 || sample.edge > 0.24
                let slot = rowStream[col]

                // If placing a 2-column CJK glyph, ensure the trailing column is also
                // clear of facial cutouts and still inside the visible horizontal falloff.
                let canPlaceWide: Bool = {
                    guard let slot, slot.isWide, col + 1 < cols, falloff > 0.24 else { return false }
                    let nextX = (CGFloat(col + 1) + 0.5) * cellWidth
                    let nextMx = Float((nextX - (centerX - halfPortrait)) / portraitSize)
                    let nextSample = mask.sample(mx: nextMx, my: my)
                    let nextCutout = nextSample.fill < 0.14 && nextSample.halo > 0.55
                    return !nextCutout
                }()

                let glyphIndex: UInt16
                let isWideCell: Bool

                if let slot, slot.isPhraseChar && (!slot.isWide || canPlaceWide) && falloff > 0.20 {
                    if slot.isWide {
                        glyphIndex = slot.glyphIndex
                        isWideCell = true
                    } else if sample.edge > 0.34 && jitter > 0.72 {
                        glyphIndex = energy > 0.65 ? 21 : 20 // '@' or '#' crisp contour accent
                        isWideCell = false
                    } else {
                        glyphIndex = slot.glyphIndex
                        isWideCell = false
                    }
                } else if let slot, !slot.isPhraseChar && falloff > 0.18 && jitter > 0.45 {
                    glyphIndex = slot.glyphIndex
                    isWideCell = false
                } else {
                    let maxIdx = falloff < 0.26 ? 6 : (rampIndices.count - 1)
                    let scaled = Int((energy * Float(maxIdx)).rounded())
                    let idx = min(max(scaled, 0), maxIdx)
                    glyphIndex = rampIndices[idx]
                    isWideCell = false
                }

                let precursorIndex = UInt8(min(precursorPalette.count - 1, Int(jitter * Float(precursorPalette.count))))

                // Target opacity: subtle enough to keep sidebar text crisp, stronger on Code Lady
                // and slightly boosted on Lady dialogue glyphs.
                let phraseBoost: Float = (slot?.isPhraseChar == true) ? 0.06 : 0
                let baseAlpha: Float
                if isCodeLady {
                    baseAlpha = min(max(0.20 + energy * 0.56 + phraseBoost, 0.14), 0.80) * min(1, falloff * 1.35 + 0.15)
                } else {
                    baseAlpha = min(max(0.08 + energy * 0.32 + phraseBoost, 0.05), 0.44) * falloff
                }

                // Lavender tint concentrates on Code Lady's body, contour, and phrase accents.
                let lavenderMix = min(max(sample.fill * 0.85 + sample.edge * 0.95 + sample.halo * 0.45, 0), 1)
                let spatialMix: Float = u * 0.55 + v * 0.45 + jitter * 0.18
                let waveBias: Float = spatialMix.truncatingRemainder(dividingBy: 1.0)
                let punctuationBoost: Float = (glyphIndex == 15 || glyphIndex == 16) ? 0.22 : 0
                let colorBias = min(max(waveBias + punctuationBoost, 0), 1)

                let coreLead = isCodeLady ? Float(0.14) : Float(0)
                let startRaw = u * 0.44 + (1 - energy) * 0.16 + jitter * 0.16 - coreLead
                let revealStart = min(max(startRaw, 0.0), 0.70)
                let revealSpan: Float = isCodeLady ? 0.26 : 0.30
                let shimmerSeed = UInt8(truncatingIfNeeded: Int(jitter * 255))

                let drawX = isWideCell ? (x + cellWidth * 0.5) : x

                result.append(Cell(
                    col: col,
                    row: row,
                    x: drawX,
                    y: y,
                    u: u,
                    glyphIndex: glyphIndex,
                    precursorIndex: precursorIndex,
                    isWide: isWideCell,
                    baseAlpha: baseAlpha,
                    lavenderMix: lavenderMix,
                    colorBias: colorBias,
                    revealStart: revealStart,
                    revealSpan: revealSpan,
                    shimmerSeed: shimmerSeed,
                    isCodeLady: isCodeLady
                ))

                if isWideCell {
                    // Advance past the second half of the 2-column CJK cell so the next
                    // glyph never overlaps it.
                    col += 1
                }
            }
        }

        return result
    }

    /// 4x4 Bayer ordered dither normalized to `[0, 1)`.
    private static func orderedDither(col: Int, row: Int) -> Float {
        let bayer4: [Float] = [
            0,  8,  2, 10,
            12, 4, 14,  6,
            3, 11,  1,  9,
            15, 7, 13,  5
        ]
        let idx = ((row & 3) << 2) | (col & 3)
        return (bayer4[idx] + 0.5) / 16.0
    }

    private static func hash01(col: Int, row: Int, salt: UInt32) -> Float {
        var h = UInt32(truncatingIfNeeded: col) &* 0x27d4_eb2d
        h ^= UInt32(truncatingIfNeeded: row) &* 0x1656_67b1
        h ^= salt
        h ^= h >> 15
        h &*= 0x85eb_ca6b
        h ^= h >> 13
        return Float(h & 0x00FF_FFFF) / Float(0x0100_0000)
    }
}

// MARK: - Code Lady Vector Mask Rasterizer

private final class CodeLadyMask: Sendable {
    static let shared = CodeLadyMask()

    struct Sample {
        let fill: Float
        let edge: Float
        let halo: Float
    }

    private let size: Int = 128
    private let fillBuffer: [Float]
    private let edgeBuffer: [Float]
    private let haloBuffer: [Float]

    private init() {
        let dim = size
        var pixels = [UInt8](repeating: 0, count: dim * dim)
        let colorSpace = CGColorSpaceCreateDeviceGray()

        pixels.withUnsafeMutableBytes { raw in
            guard let ctx = CGContext(
                data: raw.baseAddress,
                width: dim,
                height: dim,
                bitsPerComponent: 8,
                bytesPerRow: dim,
                space: colorSpace,
                bitmapInfo: CGImageAlphaInfo.none.rawValue
            ) else { return }

            ctx.setAllowsAntialiasing(true)
            ctx.setShouldAntialias(true)
            // Flip CG user space vertically so SVG coordinates (y-down) map right-side up
            // to buffer row 0 = top of the portrait.
            ctx.translateBy(x: 0, y: CGFloat(dim))
            ctx.scaleBy(x: 1, y: -1)

            // Source SVG path sits roughly in [190..840] x [190..835] of 1024x1024.
            // Fit it cleanly inside [0..dim] with ~10% breathing margin.
            let srcMin: CGFloat = 185
            let srcSpan: CGFloat = 655
            let inset = CGFloat(dim) * 0.10
            let scale = (CGFloat(dim) - inset * 2) / srcSpan
            ctx.translateBy(x: inset - srcMin * scale, y: inset - srcMin * scale)
            ctx.scaleBy(x: scale, y: scale)

            ctx.setFillColor(gray: 1.0, alpha: 1.0)
            ctx.addPath(Self.makeLadySerenePath())
            ctx.fillPath(using: .evenOdd)
        }

        let fill = pixels.map { Float($0) / 255.0 }
        self.fillBuffer = fill
        self.edgeBuffer = Self.computeEdges(fill: fill, dim: dim)
        self.haloBuffer = Self.boxBlur(Self.boxBlur(fill, dim: dim, radius: 6), dim: dim, radius: 6)
    }

    func sample(mx: Float, my: Float) -> Sample {
        guard mx >= 0, mx <= 1, my >= 0, my <= 1 else {
            return Sample(fill: 0, edge: 0, halo: 0)
        }
        let fx = mx * Float(size - 1)
        let fy = my * Float(size - 1)
        let x0 = min(max(Int(fx), 0), size - 1)
        let y0 = min(max(Int(fy), 0), size - 1)
        let x1 = min(x0 + 1, size - 1)
        let y1 = min(y0 + 1, size - 1)
        let tx = fx - Float(x0)
        let ty = fy - Float(y0)

        func bilerp(_ buf: [Float]) -> Float {
            let a = buf[y0 * size + x0]
            let b = buf[y0 * size + x1]
            let c = buf[y1 * size + x0]
            let d = buf[y1 * size + x1]
            let top = a + (b - a) * tx
            let bottom = c + (d - c) * tx
            return top + (bottom - top) * ty
        }

        return Sample(
            fill: bilerp(fillBuffer),
            edge: bilerp(edgeBuffer),
            halo: bilerp(haloBuffer)
        )
    }

    private static func computeEdges(fill: [Float], dim: Int) -> [Float] {
        var out = [Float](repeating: 0, count: dim * dim)
        for y in 1..<(dim - 1) {
            for x in 1..<(dim - 1) {
                let gx = fill[y * dim + (x + 1)] - fill[y * dim + (x - 1)]
                let gy = fill[(y + 1) * dim + x] - fill[(y - 1) * dim + x]
                let mag = min(1, sqrt(gx * gx + gy * gy) * 1.15)
                out[y * dim + x] = mag
            }
        }
        return out
    }

    private static func boxBlur(_ src: [Float], dim: Int, radius: Int) -> [Float] {
        var horiz = [Float](repeating: 0, count: dim * dim)
        let kernel = Float(radius * 2 + 1)
        for y in 0..<dim {
            let rowOffset = y * dim
            for x in 0..<dim {
                var sum: Float = 0
                for dx in -radius...radius {
                    let sx = min(max(x + dx, 0), dim - 1)
                    sum += src[rowOffset + sx]
                }
                horiz[rowOffset + x] = sum / kernel
            }
        }
        var out = [Float](repeating: 0, count: dim * dim)
        for y in 0..<dim {
            for x in 0..<dim {
                var sum: Float = 0
                for dy in -radius...radius {
                    let sy = min(max(y + dy, 0), dim - 1)
                    sum += horiz[sy * dim + x]
                }
                out[y * dim + x] = sum / kernel
            }
        }
        return out
    }

    /// Official "Psyche · Code Lady · Lady Serene" silhouette & facial cutouts
    /// (`Resources/IconSources/LadySerene-Dark-Lavender.svg`, 1024x1024 space).
    private static func makeLadySerenePath() -> CGPath {
        let path = CGMutablePath()

        // Outer cloud contour
        path.move(to: CGPoint(x: 408.91434, y: 207.72722))
        path.addCurve(to: CGPoint(x: 448.37780, y: 197.11635), control1: CGPoint(x: 421.56472, y: 202.52838), control2: CGPoint(x: 434.82601, y: 198.96271))
        path.addCurve(to: CGPoint(x: 489.24151, y: 196.78311), control1: CGPoint(x: 461.92959, y: 195.27000), control2: CGPoint(x: 475.66141, y: 195.15802))
        path.addCurve(to: CGPoint(x: 583.22905, y: 241.61442), control1: CGPoint(x: 524.39454, y: 200.81792), control2: CGPoint(x: 555.72372, y: 215.77049))
        path.addCurve(to: CGPoint(x: 584.06676, y: 242.17982), control1: CGPoint(x: 583.47531, y: 241.84765), control2: CGPoint(x: 583.75834, y: 242.03868))
        path.addCurve(to: CGPoint(x: 585.04222, y: 242.44420), control1: CGPoint(x: 584.37517, y: 242.32096), control2: CGPoint(x: 584.70474, y: 242.41029))
        path.addCurve(to: CGPoint(x: 586.05079, y: 242.37919), control1: CGPoint(x: 585.37970, y: 242.47811), control2: CGPoint(x: 585.72046, y: 242.45615))
        path.addCurve(to: CGPoint(x: 693.14489, y: 252.03111), control1: CGPoint(x: 623.18166, y: 233.25470), control2: CGPoint(x: 658.88849, y: 236.47201))
        path.addLine(to: CGPoint(x: 694.80628, y: 252.82225))
        path.addLine(to: CGPoint(x: 698.86747, y: 254.82647))
        path.addCurve(to: CGPoint(x: 775.81911, y: 339.16209), control1: CGPoint(x: 734.65341, y: 273.36554), control2: CGPoint(x: 760.31275, y: 301.50379))
        path.addCurve(to: CGPoint(x: 786.92145, y: 395.22761), control1: CGPoint(x: 783.15035, y: 357.06825), control2: CGPoint(x: 786.84234, y: 375.76554))
        path.addCurve(to: CGPoint(x: 782.17461, y: 438.23930), control1: CGPoint(x: 787.43875, y: 409.71937), control2: CGPoint(x: 785.83964, y: 424.20911))
        path.addCurve(to: CGPoint(x: 782.05691, y: 439.69527), control1: CGPoint(x: 782.05460, y: 438.71469), control2: CGPoint(x: 782.01482, y: 439.20678))
        path.addCurve(to: CGPoint(x: 782.42191, y: 441.10966), control1: CGPoint(x: 782.09899, y: 440.18377), control2: CGPoint(x: 782.22236, y: 440.66180))
        path.addCurve(to: CGPoint(x: 783.22946, y: 442.32686), control1: CGPoint(x: 782.62146, y: 441.55752), control2: CGPoint(x: 782.89440, y: 441.96891))
        path.addCurve(to: CGPoint(x: 809.38693, y: 477.52621), control1: CGPoint(x: 793.54491, y: 452.78491), control2: CGPoint(x: 802.34911, y: 464.63248))
        path.addCurve(to: CGPoint(x: 824.84347, y: 518.56647), control1: CGPoint(x: 816.42474, y: 490.41995), control2: CGPoint(x: 821.62718, y: 504.23348))
        path.addCurve(to: CGPoint(x: 793.64615, y: 654.11527), control1: CGPoint(x: 834.99645, y: 568.69843), control2: CGPoint(x: 824.57976, y: 613.89894))
        path.addLine(to: CGPoint(x: 788.84656, y: 659.91697))
        path.addCurve(to: CGPoint(x: 753.72550, y: 689.97567), control1: CGPoint(x: 778.65745, y: 671.58496), control2: CGPoint(x: 766.82681, y: 681.71033))
        path.addCurve(to: CGPoint(x: 711.47298, y: 708.73036), control1: CGPoint(x: 740.62420, y: 698.24101), control2: CGPoint(x: 726.39130, y: 704.55859))
        path.addCurve(to: CGPoint(x: 710.25038, y: 709.30490), control1: CGPoint(x: 711.03756, y: 708.85582), control2: CGPoint(x: 710.62487, y: 709.04976))
        path.addCurve(to: CGPoint(x: 709.26828, y: 710.23243), control1: CGPoint(x: 709.87589, y: 709.56003), control2: CGPoint(x: 709.54438, y: 709.87313))
        path.addCurve(to: CGPoint(x: 708.62488, y: 711.42024), control1: CGPoint(x: 708.99217, y: 710.59174), control2: CGPoint(x: 708.77499, y: 710.99269))
        path.addCurve(to: CGPoint(x: 682.59634, y: 763.95200), control1: CGPoint(x: 701.90018, y: 730.82956), control2: CGPoint(x: 695.14911, y: 747.39078))
        path.addCurve(to: CGPoint(x: 552.11084, y: 828.58821), control1: CGPoint(x: 650.97708, y: 805.67149), control2: CGPoint(x: 604.48437, y: 828.87829))
        path.addCurve(to: CGPoint(x: 441.08741, y: 782.80752), control1: CGPoint(x: 510.36498, y: 828.37723), control2: CGPoint(x: 473.36595, y: 813.10822))
        path.addCurve(to: CGPoint(x: 439.98110, y: 782.09826), control1: CGPoint(x: 440.76233, y: 782.50903), control2: CGPoint(x: 440.38803, y: 782.26907))
        path.addCurve(to: CGPoint(x: 438.70000, y: 781.80544), control1: CGPoint(x: 439.57416, y: 781.92746), control2: CGPoint(x: 439.14073, y: 781.82839))
        path.addCurve(to: CGPoint(x: 437.39542, y: 781.96364), control1: CGPoint(x: 438.25927, y: 781.78249), control2: CGPoint(x: 437.81789, y: 781.83602))
        path.addCurve(to: CGPoint(x: 395.09575, y: 786.84234), control1: CGPoint(x: 423.73505, y: 786.36765), control2: CGPoint(x: 409.96920, y: 787.00057))
        path.addCurve(to: CGPoint(x: 359.94328, y: 782.54429), control1: CGPoint(x: 383.25323, y: 786.74669), control2: CGPoint(x: 371.45998, y: 785.30475))
        path.addCurve(to: CGPoint(x: 326.66207, y: 770.43935), control1: CGPoint(x: 348.42658, y: 779.78383), control2: CGPoint(x: 337.26112, y: 775.72277))
        path.addCurve(to: CGPoint(x: 295.62616, y: 750.25651), control1: CGPoint(x: 315.56958, y: 764.93720), control2: CGPoint(x: 305.15436, y: 758.16412))
        path.addCurve(to: CGPoint(x: 270.06912, y: 723.47195), control1: CGPoint(x: 286.09796, y: 742.34890), control2: CGPoint(x: 277.52137, y: 733.36038))
        path.addCurve(to: CGPoint(x: 255.53850, y: 701.82107), control1: CGPoint(x: 264.71574, y: 716.37806), control2: CGPoint(x: 259.41509, y: 709.70610))
        path.addCurve(to: CGPoint(x: 242.48468, y: 667.98661), control1: CGPoint(x: 250.19196, y: 690.95257), control2: CGPoint(x: 245.82344, y: 679.62974))
        path.addCurve(to: CGPoint(x: 237.11323, y: 627.61424), control1: CGPoint(x: 238.99375, y: 654.81052), control2: CGPoint(x: 237.18886, y: 641.24472))
        path.addCurve(to: CGPoint(x: 242.03636, y: 587.18475), control1: CGPoint(x: 237.03761, y: 613.98376), control2: CGPoint(x: 238.69186, y: 600.39876))
        path.addCurve(to: CGPoint(x: 242.25263, y: 586.22099), control1: CGPoint(x: 242.14458, y: 586.87269), control2: CGPoint(x: 242.21713, y: 586.54938))
        path.addCurve(to: CGPoint(x: 242.24733, y: 585.23327), control1: CGPoint(x: 242.28814, y: 585.89261), control2: CGPoint(x: 242.28636, y: 585.56126))
        path.addCurve(to: CGPoint(x: 241.89878, y: 584.30885), control1: CGPoint(x: 242.18246, y: 584.90815), control2: CGPoint(x: 242.06471, y: 584.59587))
        path.addCurve(to: CGPoint(x: 241.27159, y: 583.54551), control1: CGPoint(x: 241.73285, y: 584.02183), control2: CGPoint(x: 241.52097, y: 583.76396))
        path.addCurve(to: CGPoint(x: 219.87076, y: 556.51896), control1: CGPoint(x: 233.16828, y: 575.34889), control2: CGPoint(x: 225.99148, y: 566.28550))
        path.addCurve(to: CGPoint(x: 204.87911, y: 525.47577), control1: CGPoint(x: 213.75005, y: 546.75243), control2: CGPoint(x: 208.72258, y: 536.34205))
        path.addCurve(to: CGPoint(x: 196.09745, y: 483.57167), control1: CGPoint(x: 199.77430, y: 512.05416), control2: CGPoint(x: 196.81092, y: 497.91355))
        path.addCurve(to: CGPoint(x: 201.05527, y: 427.34793), control1: CGPoint(x: 194.82215, y: 464.68670), control2: CGPoint(x: 196.49478, y: 445.71830))
        path.addCurve(to: CGPoint(x: 269.01427, y: 335.23276), control1: CGPoint(x: 212.92238, y: 388.21283), control2: CGPoint(x: 235.57538, y: 357.51656))
        path.addCurve(to: CGPoint(x: 290.16410, y: 323.68210), control1: CGPoint(x: 276.45099, y: 330.27494), control2: CGPoint(x: 283.51852, y: 326.42472))
        path.addCurve(to: CGPoint(x: 312.86984, y: 315.66521), control1: CGPoint(x: 297.70631, y: 320.51754), control2: CGPoint(x: 305.27489, y: 317.88040))
        path.addCurve(to: CGPoint(x: 313.87842, y: 315.17303), control1: CGPoint(x: 313.23096, y: 315.55812), control2: CGPoint(x: 313.57179, y: 315.39180))
        path.addCurve(to: CGPoint(x: 314.67198, y: 314.37948), control1: CGPoint(x: 314.18505, y: 314.95427), control2: CGPoint(x: 314.45321, y: 314.68610))
        path.addCurve(to: CGPoint(x: 315.16415, y: 313.37090), control1: CGPoint(x: 314.89074, y: 314.07285), control2: CGPoint(x: 315.05706, y: 313.73202))
        path.addCurve(to: CGPoint(x: 326.83730, y: 283.50337), control1: CGPoint(x: 318.03645, y: 303.04635), control2: CGPoint(x: 321.94748, y: 293.03941))
        path.addCurve(to: CGPoint(x: 344.27814, y: 256.59336), control1: CGPoint(x: 331.72712, y: 273.96733), control2: CGPoint(x: 337.57057, y: 264.95128))
        path.addCurve(to: CGPoint(x: 408.91434, y: 207.72722), control1: CGPoint(x: 362.21066, y: 234.28318), control2: CGPoint(x: 383.75606, y: 217.98568))
        path.closeSubpath()

        // Left serene eye cutout
        path.move(to: CGPoint(x: 309.33608, y: 459.65285))
        path.addCurve(to: CGPoint(x: 320.14834, y: 457.54314), control1: CGPoint(x: 312.50064, y: 456.48828), control2: CGPoint(x: 315.92892, y: 455.96086))
        path.addCurve(to: CGPoint(x: 335.18002, y: 467.56425), control1: CGPoint(x: 324.36776, y: 459.12542), control2: CGPoint(x: 329.11460, y: 462.81741))
        path.addCurve(to: CGPoint(x: 370.78135, y: 485.76049), control1: CGPoint(x: 347.04713, y: 477.58537), control2: CGPoint(x: 359.17796, y: 483.38707))
        path.addCurve(to: CGPoint(x: 402.69070, y: 482.59593), control1: CGPoint(x: 382.12104, y: 488.13392), control2: CGPoint(x: 392.93330, y: 486.81535))
        path.addCurve(to: CGPoint(x: 425.37007, y: 467.56425), control1: CGPoint(x: 411.65697, y: 478.64023), control2: CGPoint(x: 419.04095, y: 473.36595))
        path.addCurve(to: CGPoint(x: 441.45661, y: 449.36801), control1: CGPoint(x: 431.43549, y: 461.76255), control2: CGPoint(x: 436.70976, y: 455.43343))
        path.addCurve(to: CGPoint(x: 451.47772, y: 445.14860), control1: CGPoint(x: 444.35746, y: 445.14860), control2: CGPoint(x: 448.31316, y: 444.09374))
        path.addCurve(to: CGPoint(x: 457.80685, y: 455.69714), control1: CGPoint(x: 454.64229, y: 446.46716), control2: CGPoint(x: 457.01571, y: 450.15916))
        path.addCurve(to: CGPoint(x: 446.99459, y: 499.73732), control1: CGPoint(x: 459.38913, y: 470.46510), control2: CGPoint(x: 455.16971, y: 486.02421))
        path.addCurve(to: CGPoint(x: 412.97553, y: 533.22895), control1: CGPoint(x: 438.81947, y: 513.45042), control2: CGPoint(x: 426.68864, y: 525.31754))
        path.addCurve(to: CGPoint(x: 362.86995, y: 541.40407), control1: CGPoint(x: 396.62529, y: 542.45892), control2: CGPoint(x: 378.95648, y: 544.56863))
        path.addCurve(to: CGPoint(x: 321.20319, y: 518.46098), control1: CGPoint(x: 346.51970, y: 538.23951), control2: CGPoint(x: 331.75174, y: 530.06438))
        path.addCurve(to: CGPoint(x: 307.49008, y: 488.39763), control1: CGPoint(x: 315.92892, y: 512.92300), control2: CGPoint(x: 310.12722, y: 500.52846))
        path.addCurve(to: CGPoint(x: 309.33608, y: 459.65285), control1: CGPoint(x: 304.58924, y: 476.26680), control2: CGPoint(x: 304.58924, y: 464.39969))
        path.closeSubpath()

        // Right serene eye cutout
        path.move(to: CGPoint(x: 685.39171, y: 390.03245))
        path.addCurve(to: CGPoint(x: 678.27144, y: 391.61473), control1: CGPoint(x: 682.22714, y: 388.18645), control2: CGPoint(x: 679.85372, y: 388.97759))
        path.addCurve(to: CGPoint(x: 673.52459, y: 404.53670), control1: CGPoint(x: 676.42544, y: 393.98815), control2: CGPoint(x: 675.10688, y: 398.73500))
        path.addCurve(to: CGPoint(x: 657.43806, y: 431.43549), control1: CGPoint(x: 670.36003, y: 416.93124), control2: CGPoint(x: 664.55833, y: 425.89750))
        path.addCurve(to: CGPoint(x: 632.38527, y: 439.08318), control1: CGPoint(x: 650.31780, y: 437.23719), control2: CGPoint(x: 641.61525, y: 439.61061))
        path.addCurve(to: CGPoint(x: 607.85990, y: 433.28148), control1: CGPoint(x: 623.68272, y: 438.55576), control2: CGPoint(x: 615.50760, y: 436.44605))
        path.addCurve(to: CGPoint(x: 585.70796, y: 422.99665), control1: CGPoint(x: 599.94849, y: 430.38063), control2: CGPoint(x: 592.56451, y: 426.68864))
        path.addCurve(to: CGPoint(x: 574.89570, y: 422.73294), control1: CGPoint(x: 580.96111, y: 420.35952), control2: CGPoint(x: 577.00541, y: 420.62323))
        path.addCurve(to: CGPoint(x: 574.36827, y: 434.07262), control1: CGPoint(x: 572.78599, y: 425.10636), control2: CGPoint(x: 572.52228, y: 429.06207))
        path.addCurve(to: CGPoint(x: 603.37677, y: 469.14654), control1: CGPoint(x: 580.16997, y: 447.78573), control2: CGPoint(x: 590.71852, y: 459.91656))
        path.addCurve(to: CGPoint(x: 644.51610, y: 487.34278), control1: CGPoint(x: 616.03502, y: 478.64023), control2: CGPoint(x: 630.80299, y: 484.96935))
        path.addCurve(to: CGPoint(x: 684.33685, y: 478.11280), control1: CGPoint(x: 660.86634, y: 489.97991), control2: CGPoint(x: 674.31574, y: 486.02421))
        path.addCurve(to: CGPoint(x: 703.06052, y: 445.14860), control1: CGPoint(x: 694.62168, y: 470.20139), control2: CGPoint(x: 700.95081, y: 458.33428))
        path.addCurve(to: CGPoint(x: 699.10482, y: 414.55782), control1: CGPoint(x: 704.11537, y: 438.55576), control2: CGPoint(x: 702.79681, y: 426.16122))
        path.addCurve(to: CGPoint(x: 685.39171, y: 390.03245), control1: CGPoint(x: 695.67654, y: 403.21813), control2: CGPoint(x: 690.40227, y: 392.93330))
        path.closeSubpath()

        // Serene smile cutout
        path.move(to: CGPoint(x: 499.73732, y: 564.87458))
        path.addCurve(to: CGPoint(x: 517.40613, y: 564.87458), control1: CGPoint(x: 504.48416, y: 562.76487), control2: CGPoint(x: 510.28586, y: 563.55601))
        path.addCurve(to: CGPoint(x: 542.19521, y: 566.72058), control1: CGPoint(x: 524.52640, y: 565.92944), control2: CGPoint(x: 532.70152, y: 567.51172))
        path.addCurve(to: CGPoint(x: 573.31342, y: 559.07288), control1: CGPoint(x: 553.79861, y: 566.45686), control2: CGPoint(x: 564.08344, y: 563.55601))
        path.addCurve(to: CGPoint(x: 597.83878, y: 541.14036), control1: CGPoint(x: 582.54339, y: 554.58975), control2: CGPoint(x: 590.71852, y: 548.52434))
        path.addCurve(to: CGPoint(x: 607.59619, y: 540.61293), control1: CGPoint(x: 601.79449, y: 537.18465), control2: CGPoint(x: 605.22277, y: 537.71208))
        path.addCurve(to: CGPoint(x: 609.44218, y: 555.11718), control1: CGPoint(x: 609.96961, y: 543.51378), control2: CGPoint(x: 611.02447, y: 548.78805))
        path.addCurve(to: CGPoint(x: 588.60881, y: 597.31136), control1: CGPoint(x: 604.95905, y: 573.57713), control2: CGPoint(x: 597.31136, y: 587.55395))
        path.addCurve(to: CGPoint(x: 557.49060, y: 614.45274), control1: CGPoint(x: 579.64254, y: 606.80505), control2: CGPoint(x: 569.09400, y: 612.34303))
        path.addCurve(to: CGPoint(x: 524.52640, y: 609.44218), control1: CGPoint(x: 545.62349, y: 616.03502), control2: CGPoint(x: 534.28380, y: 613.92532))
        path.addCurve(to: CGPoint(x: 500.79217, y: 587.81767), control1: CGPoint(x: 514.50528, y: 604.69534), control2: CGPoint(x: 506.33016, y: 597.31136))
        path.addCurve(to: CGPoint(x: 496.04533, y: 574.10456), control1: CGPoint(x: 498.41875, y: 583.33454), control2: CGPoint(x: 496.57275, y: 578.32398))
        path.addCurve(to: CGPoint(x: 499.73732, y: 564.87458), control1: CGPoint(x: 495.51790, y: 569.62143), control2: CGPoint(x: 496.57275, y: 566.19315))
        path.closeSubpath()

        return path
    }
}
