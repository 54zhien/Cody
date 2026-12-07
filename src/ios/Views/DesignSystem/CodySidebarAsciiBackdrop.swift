import CoreImage
import SwiftUI
import UIKit

/// Pre-renders a heavily Gaussian-blurred @0.5x copy of the active ASCII field once
/// per sidebar layout size so drawer option rows can sample localized blurred ASCII mist
/// without running live per-row `CABackdropLayer` blurs during scrolling.
@MainActor
final class CodySidebarAsciiBlurCache: ObservableObject {
    static let shared = CodySidebarAsciiBlurCache()

    struct Entry {
        let size: CGSize
        let isDark: Bool
        let image: UIImage
    }

    @Published private(set) var entry: Entry?
    private var inFlightKey: String?

    func prepareIfNeeded(field: CodySidebarAsciiField, isDark: Bool) {
        let key = "\(Int(field.size.width.rounded()))x\(Int(field.size.height.rounded()))-\(isDark)"
        if let entry,
           abs(entry.size.width - field.size.width) <= 1,
           abs(entry.size.height - field.size.height) <= 1,
           entry.isDark == isDark {
            return
        }
        guard inFlightKey != key else { return }
        inFlightKey = key

        let snapshotField = field
        Task.detached(priority: .userInitiated) { [weak self] in
            guard let cgBlurred = Self.renderBlurredAsciiCGImage(field: snapshotField, isDark: isDark) else {
                await MainActor.run { [weak self] in
                    guard let self, self.inFlightKey == key else { return }
                    self.inFlightKey = nil
                }
                return
            }
            await MainActor.run { [weak self] in
                guard let self, self.inFlightKey == key else { return }
                let blurred = UIImage(cgImage: cgBlurred, scale: 0.5, orientation: .up)
                self.entry = Entry(size: snapshotField.size, isDark: isDark, image: blurred)
                self.inFlightKey = nil
            }
        }
    }

    nonisolated private static func renderBlurredAsciiCGImage(
        field: CodySidebarAsciiField,
        isDark: Bool
    ) -> CGImage? {
        let size = field.size
        guard size.width > 1, size.height > 1 else { return nil }

        let format = UIGraphicsImageRendererFormat()
        format.scale = 0.5
        format.opaque = false

        let font = UIFont.monospacedSystemFont(ofSize: CodySidebarAsciiField.fontSize, weight: .semibold)
        let uiColors: [UIColor] = isDark
            ? [
                UIColor(red: 0.90, green: 0.92, blue: 0.98, alpha: 1),
                UIColor(red: 0.66, green: 0.65, blue: 0.96, alpha: 1),
                UIColor(red: 0.80, green: 0.62, blue: 0.96, alpha: 1),
                UIColor(red: 0.95, green: 0.67, blue: 0.82, alpha: 1),
                UIColor(red: 0.59, green: 0.82, blue: 0.97, alpha: 1),
                UIColor(red: 0.96, green: 0.88, blue: 0.72, alpha: 1)
            ]
            : [
                UIColor(red: 0.16, green: 0.17, blue: 0.25, alpha: 1),
                UIColor(red: 0.37, green: 0.35, blue: 0.71, alpha: 1),
                UIColor(red: 0.50, green: 0.30, blue: 0.68, alpha: 1),
                UIColor(red: 0.72, green: 0.31, blue: 0.50, alpha: 1),
                UIColor(red: 0.23, green: 0.48, blue: 0.70, alpha: 1),
                UIColor(red: 0.58, green: 0.43, blue: 0.22, alpha: 1)
            ]

        let schemeScale: Float = isDark ? 1.0 : 0.76
        let palette = CodySidebarAsciiField.glyphPalette

        let raw = UIGraphicsImageRenderer(size: size, format: format).image { _ in
            for cell in field.cells {
                let tier = CodySidebarAsciiBackdrop.colorTierForPrebake(
                    lavenderMix: cell.lavenderMix,
                    colorBias: cell.colorBias
                )
                let alpha = CGFloat(min(max(cell.baseAlpha * schemeScale * 1.15, 0.02), 1))
                let color = uiColors[tier].withAlphaComponent(alpha)
                let attrs: [NSAttributedString.Key: Any] = [
                    .font: font,
                    .foregroundColor: color
                ]
                let glyph = palette[Int(cell.glyphIndex)] as NSString
                let glyphSize = glyph.size(withAttributes: attrs)
                let point = CGPoint(x: cell.x - glyphSize.width * 0.5, y: cell.y - glyphSize.height * 0.5)
                glyph.draw(at: point, withAttributes: attrs)
            }
        }

        guard let ciInput = CIImage(image: raw),
              let blur = CIFilter(name: "CIGaussianBlur") else {
            return nil
        }
        blur.setValue(ciInput.clampedToExtent(), forKey: kCIInputImageKey)
        blur.setValue(9.5, forKey: kCIInputRadiusKey)

        guard let output = blur.outputImage?.cropped(to: ciInput.extent) else {
            return nil
        }
        let context = CIContext(options: [.useSoftwareRenderer: false])
        return context.createCGImage(output, from: ciInput.extent)
    }
}

/// Renders the gradual-reveal ("渐显") ASCII art backdrop for the Cody sidebar,
/// weaving Lady's questions to Master, praises, and interjections into a
/// left-to-right diminishing, multi-tone Lady character matrix with living motion.
struct CodySidebarAsciiBackdrop: View {
    let visibility: CGFloat
    let isOpen: Bool
    var isDragging: Bool = false

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var field: CodySidebarAsciiField?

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

            TimelineView(.animation(minimumInterval: 1.0 / 15.0, paused: !animateShimmer)) { timeline in
                let shimmerPhase = animateShimmer ? timeline.date.timeIntervalSinceReferenceDate : 0

                Canvas(rendersAsynchronously: animateShimmer) { context, size in
                    guard vis > 0.004, size.width > 1, size.height > 1 else { return }

                    let renderField: CodySidebarAsciiField
                    if let activeField,
                       abs(activeField.size.width - size.width) <= 1,
                       abs(activeField.size.height - size.height) <= 1 {
                        renderField = activeField
                    } else {
                        renderField = CodySidebarAsciiField(size: size)
                    }

                    let palette = LadyPalette(isDark: isDark)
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
            .onAppear { updateFieldIfNeeded(for: currentSize, isDark: isDark) }
            .onChange(of: currentSize) { newSize in updateFieldIfNeeded(for: newSize, isDark: isDark) }
            .onChange(of: isDark) { newDark in updateFieldIfNeeded(for: currentSize, isDark: newDark) }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private struct LadyPalette {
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
        cells: [CodySidebarAsciiField.Cell],
        vis: Float,
        reduceMotion: Bool,
        animateShimmer: Bool,
        time: Float,
        schemeScale: Float,
        palette: LadyPalette
    ) {
        let font = Font.system(size: CodySidebarAsciiField.fontSize, weight: .medium, design: .monospaced)
        let boldFont = Font.system(size: CodySidebarAsciiField.fontSize, weight: .semibold, design: .monospaced)

        let precursorGlyphs = CodySidebarAsciiField.precursorPalette.map {
            context.resolve(Text($0).font(font).foregroundColor(palette.periwinkleLavender))
        }
        var glyphCache: [Int: GraphicsContext.ResolvedText] = [:]
        glyphCache.reserveCapacity(140)

        func resolvedGlyph(index: Int, tier: Int) -> GraphicsContext.ResolvedText {
            let key = (tier << 12) | index
            if let cached = glyphCache[key] { return cached }
            let ch = CodySidebarAsciiField.glyphPalette[index]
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
                if !cell.isCodeLady || combined > 0.55 {
                    driftOffsetY = CGFloat(combined * (cell.isCodeLady ? 0.75 : 1.35))
                }

                // Living glyph sparkle: ~20% of ambient cells and contour highlights
                // gently pulse through expressive precursor/sparkle glyphs.
                if !cell.isCodeLady && cell.shimmerSeed < 56 && combined > 0.64 {
                    let pIdx = Int(cell.precursorIndex) % precursorGlyphs.count
                    twinklePrecursorIndex = pIdx
                } else if cell.isCodeLady && cell.shimmerSeed < 28 && combined > 0.78 {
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
                let tier = selectLadyColorTier(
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

    nonisolated static func colorTierForPrebake(lavenderMix: Float, colorBias: Float) -> Int {
        selectLadyColorTier(lavenderMix: lavenderMix, colorBias: colorBias, hueShift: 0, shimmerBoost: 1.0)
    }

    nonisolated private static func selectLadyColorTier(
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
        // Lady core & phrase accents sweep across Periwinkle -> Orchid -> Sakura Rose -> Ice Blue.
        if hue < 0.30 { return 1 }          // periwinkleLavender
        if hue < 0.58 { return 2 }          // orchidViolet
        if hue < 0.84 { return 3 }          // sakuraRose
        return 4                            // iceBlue
    }

    private func resolvedField(for size: CGSize) -> CodySidebarAsciiField? {
        guard let field,
              abs(field.size.width - size.width) <= 1,
              abs(field.size.height - size.height) <= 1 else {
            return nil
        }
        return field
    }

    private func updateFieldIfNeeded(for size: CGSize, isDark: Bool) {
        guard size.width > 1, size.height > 1 else { return }
        if let existing = resolvedField(for: size) {
            CodySidebarAsciiBlurCache.shared.prepareIfNeeded(field: existing, isDark: isDark)
        } else {
            let built = CodySidebarAsciiField(size: size)
            field = built
            CodySidebarAsciiBlurCache.shared.prepareIfNeeded(field: built, isDark: isDark)
        }
    }
}
