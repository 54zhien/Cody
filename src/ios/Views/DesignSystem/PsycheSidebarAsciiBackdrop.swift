import SwiftUI

/// Renders the gradual-reveal ("渐显") ASCII art backdrop for the Psyche sidebar,
/// weaving Psyche's questions to Master, praises, and interjections into a
/// left-to-right diminishing, multi-tone Psyche character matrix with living motion.
struct PsycheSidebarAsciiBackdrop: View {
    let visibility: CGFloat
    let isOpen: Bool
    var isDragging: Bool = false

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var field: PsycheSidebarAsciiField?

    private var shouldAnimateShimmer: Bool {
        isOpen && visibility >= 0.96 && !reduceMotion
    }

    var body: some View {
        GeometryReader { proxy in
            let currentSize = proxy.size
            let activeField = resolvedField(for: currentSize)
            let isDark = colorScheme == .dark
            let animateShimmer = shouldAnimateShimmer
            let reduce = reduceMotion
            let rawVis = min(max(Float(visibility), 0), 1)
            // During spring-close, hold the ASCII dissolve slightly longer against the
            // critically-damped curve so the reverse shrink/peel effect reads as clearly
            // as the opening growth; during finger drags, track 1:1.
            let isSpringClosing = !isOpen && !isDragging
            let vis: Float = isSpringClosing && !reduce ? pow(rawVis, Float(0.52)) : rawVis

            TimelineView(.animation(minimumInterval: 1.0 / 12.0, paused: !animateShimmer)) { timeline in
                let shimmerPhase = animateShimmer ? timeline.date.timeIntervalSinceReferenceDate : 0

                Canvas(rendersAsynchronously: animateShimmer) { context, size in
                    guard vis > 0.004, size.width > 1, size.height > 1 else { return }

                    let renderField: PsycheSidebarAsciiField
                    if let activeField,
                       abs(activeField.size.width - size.width) <= 1,
                       abs(activeField.size.height - size.height) <= 1 {
                        renderField = activeField
                    } else {
                        renderField = PsycheSidebarAsciiField(size: size)
                    }

                    let palette = PsychePalette(isDark: isDark)
                    let schemeScale: Float = isDark ? 1.0 : 0.76
                    let time = Float(shimmerPhase.truncatingRemainder(dividingBy: 3600))

                    Self.drawCells(
                        in: &context,
                        cells: renderField.cells,
                        vis: vis,
                        reduceMotion: reduce,
                        animateShimmer: animateShimmer,
                        time: time,
                        schemeScale: schemeScale,
                        palette: palette
                    )
                }
            }
            .onAppear { updateFieldIfNeeded(for: currentSize) }
            .onChange(of: currentSize) { newSize in updateFieldIfNeeded(for: newSize) }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private struct PsychePalette {
        let mistNeutral: Color
        let periwinkleLavender: Color
        let orchidViolet: Color
        let sakuraRose: Color
        let iceBlue: Color
        let champagneHighlight: Color

        init(isDark: Bool) {
            if isDark {
                mistNeutral = Color(red: 0.90, green: 0.92, blue: 0.98)
                periwinkleLavender = Color(red: 0.66, green: 0.65, blue: 0.96)
                orchidViolet = Color(red: 0.80, green: 0.62, blue: 0.96)
                sakuraRose = Color(red: 0.95, green: 0.67, blue: 0.82)
                iceBlue = Color(red: 0.59, green: 0.82, blue: 0.97)
                champagneHighlight = Color(red: 0.96, green: 0.88, blue: 0.72)
            } else {
                mistNeutral = Color(red: 0.16, green: 0.17, blue: 0.25)
                periwinkleLavender = Color(red: 0.37, green: 0.35, blue: 0.71)
                orchidViolet = Color(red: 0.50, green: 0.30, blue: 0.68)
                sakuraRose = Color(red: 0.72, green: 0.31, blue: 0.50)
                iceBlue = Color(red: 0.23, green: 0.48, blue: 0.70)
                champagneHighlight = Color(red: 0.58, green: 0.43, blue: 0.22)
            }
        }

        func color(forTier tier: Int) -> Color {
            switch tier {
            case 1: return periwinkleLavender
            case 2: return orchidViolet
            case 3: return sakuraRose
            case 4: return iceBlue
            case 5: return champagneHighlight
            default: return mistNeutral
            }
        }
    }

    private static func drawCells(
        in context: inout GraphicsContext,
        cells: [PsycheSidebarAsciiField.Cell],
        vis: Float,
        reduceMotion: Bool,
        animateShimmer: Bool,
        time: Float,
        schemeScale: Float,
        palette: PsychePalette
    ) {
        let font = Font.system(size: PsycheSidebarAsciiField.fontSize, weight: .medium, design: .monospaced)
        let boldFont = Font.system(size: PsycheSidebarAsciiField.fontSize, weight: .semibold, design: .monospaced)

        let precursorGlyphs = PsycheSidebarAsciiField.precursorPalette.map {
            context.resolve(Text($0).font(font).foregroundColor(palette.periwinkleLavender))
        }
        var glyphCache: [Int: GraphicsContext.ResolvedText] = [:]
        glyphCache.reserveCapacity(140)

        func resolvedGlyph(index: Int, tier: Int) -> GraphicsContext.ResolvedText {
            let key = (tier << 12) | index
            if let cached = glyphCache[key] { return cached }
            let ch = PsycheSidebarAsciiField.glyphPalette[index]
            let useFont: Font = (tier == 0) ? font : boldFont
            let color = palette.color(forTier: tier)
            let resolved = context.resolve(Text(ch).font(useFont).foregroundColor(color))
            glyphCache[key] = resolved
            return resolved
        }

        let primaryTime: Float = time * 1.9
        let secondaryTime: Float = time * 1.15
        let hueDriftTime: Float = time * 0.22
        let precursorTailCount = max(1, precursorGlyphs.count - 2)

        for cell in cells {
            let revealAlpha: Float
            let resolveProgress: Float

            if reduceMotion {
                revealAlpha = vis
                resolveProgress = 1
            } else {
                let local = min(max((vis - cell.revealStart) / cell.revealSpan, 0), 1)
                guard local > 0.008 else { continue }
                revealAlpha = local * local * (3 - 2 * local)
                resolveProgress = local
            }

            var shimmerMul: Float = 1.0
            var driftOffsetY: CGFloat = 0
            var twinklePrecursorIndex: Int? = nil
            var hueWaveShift: Float = 0

            if animateShimmer {
                let colTerm: Float = Float(cell.col) * 0.16
                let rowTerm: Float = Float(cell.row) * 0.105
                let seedTerm: Float = Float(cell.shimmerSeed) * 0.031
                let angle1: Float = primaryTime + colTerm + rowTerm + seedTerm
                let wave1: Float = sin(angle1)

                let colTerm2: Float = Float(cell.col) * 0.08
                let rowTerm2: Float = Float(cell.row) * 0.19
                let angle2: Float = secondaryTime - colTerm2 + rowTerm2
                let wave2: Float = cos(angle2)

                let combined: Float = wave1 * 0.62 + wave2 * 0.38
                let normalizedWave: Float = combined * 0.5 + 0.5
                shimmerMul = 0.72 + 0.50 * normalizedWave
                let driftAngle: Float = hueDriftTime + colTerm * 0.5
                let driftNorm: Float = sin(driftAngle) * 0.5 + 0.5
                hueWaveShift = normalizedWave * 0.28 + driftNorm * 0.16

                // Gentle stardust vertical float for outer particles and shimmer peaks.
                if !cell.isPsyche || combined > 0.55 {
                    driftOffsetY = CGFloat(combined * (cell.isPsyche ? 0.75 : 1.35))
                }

                // Living glyph sparkle: ~20% of ambient cells and contour highlights
                // gently pulse through expressive precursor/sparkle glyphs.
                if !cell.isPsyche && cell.shimmerSeed < 56 && combined > 0.64 {
                    let pIdx = Int(cell.precursorIndex) % precursorGlyphs.count
                    twinklePrecursorIndex = pIdx
                } else if cell.isPsyche && cell.shimmerSeed < 28 && combined > 0.78 {
                    twinklePrecursorIndex = 2 + (Int(cell.shimmerSeed) % precursorTailCount)
                }
            }

            let alpha = Double(min(1, cell.baseAlpha * revealAlpha * shimmerMul) * schemeScale)
            guard alpha > 0.01 else { continue }

            let resolvedText: GraphicsContext.ResolvedText
            if !reduceMotion && resolveProgress < 0.58 {
                let stepIdx = resolveProgress < 0.26
                    ? Int(cell.precursorIndex % 2)
                    : Int(2 + (Int(cell.precursorIndex) % precursorTailCount))
                resolvedText = precursorGlyphs[stepIdx]
            } else if let twinkleIdx = twinklePrecursorIndex {
                resolvedText = precursorGlyphs[twinkleIdx]
            } else {
                let tier = selectPsycheColorTier(
                    lavenderMix: cell.lavenderMix,
                    colorBias: cell.colorBias,
                    hueShift: hueWaveShift,
                    shimmerBoost: shimmerMul
                )
                resolvedText = resolvedGlyph(index: Int(cell.glyphIndex), tier: tier)
            }

            context.opacity = alpha
            context.draw(resolvedText, at: CGPoint(x: cell.x, y: cell.y + driftOffsetY), anchor: .center)
        }
    }

    private static func selectPsycheColorTier(
        lavenderMix: Float,
        colorBias: Float,
        hueShift: Float,
        shimmerBoost: Float
    ) -> Int {
        // High shimmer peak or strong punctuation bias earns a champagne highlight.
        if shimmerBoost > 1.15 && colorBias > 0.66 {
            return 5 // champagneHighlight
        }
        let hue: Float = (colorBias + hueShift).truncatingRemainder(dividingBy: 1.0)
        if lavenderMix < 0.22 {
            // Outer field alternates softly between mist neutral, ice blue, and faint blush/lavender.
            if hue < 0.44 { return 0 }      // mistNeutral
            if hue < 0.68 { return 4 }      // iceBlue
            if hue < 0.86 { return 1 }      // periwinkleLavender
            return 3                        // sakuraRose
        }
        // Psyche core & phrase accents sweep across Periwinkle -> Orchid -> Sakura Rose -> Ice Blue.
        if hue < 0.30 { return 1 }          // periwinkleLavender
        if hue < 0.58 { return 2 }          // orchidViolet
        if hue < 0.84 { return 3 }          // sakuraRose
        return 4                            // iceBlue
    }

    private func resolvedField(for size: CGSize) -> PsycheSidebarAsciiField? {
        guard let field,
              abs(field.size.width - size.width) <= 1,
              abs(field.size.height - size.height) <= 1 else {
            return nil
        }
        return field
    }

    private func updateFieldIfNeeded(for size: CGSize) {
        guard size.width > 1, size.height > 1 else { return }
        if resolvedField(for: size) == nil {
            field = PsycheSidebarAsciiField(size: size)
        }
    }
}
