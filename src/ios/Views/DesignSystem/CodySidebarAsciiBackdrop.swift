import SwiftUI

/// Renders the gradual-reveal ("渐显") Code Lady ASCII art backdrop for the
/// Cody sidebar, with character density diminishing from left to right.
struct CodySidebarAsciiBackdrop: View {
    let visibility: CGFloat
    let isOpen: Bool

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var field: CodySidebarAsciiField?

    private var shouldAnimateShimmer: Bool {
        isOpen && visibility >= 0.98 && !reduceMotion
    }

    var body: some View {
        GeometryReader { proxy in
            let currentSize = proxy.size
            let activeField = resolvedField(for: currentSize)
            let isDark = colorScheme == .dark
            let animateShimmer = shouldAnimateShimmer
            let reduce = reduceMotion
            let vis = min(max(Float(visibility), 0), 1)

            TimelineView(.animation(minimumInterval: 1.0 / 20.0, paused: !animateShimmer)) { timeline in
                let shimmerPhase = animateShimmer ? timeline.date.timeIntervalSinceReferenceDate : 0

                Canvas { context, size in
                    guard vis > 0.004, size.width > 1, size.height > 1 else { return }

                    let renderField: CodySidebarAsciiField
                    if let activeField,
                       abs(activeField.size.width - size.width) <= 1,
                       abs(activeField.size.height - size.height) <= 1 {
                        renderField = activeField
                    } else {
                        renderField = CodySidebarAsciiField(size: size)
                    }

                    let font = Font.system(size: CodySidebarAsciiField.fontSize, weight: .medium, design: .monospaced)
                    let boldFont = Font.system(size: CodySidebarAsciiField.fontSize, weight: .semibold, design: .monospaced)

                    let neutralColor: Color = isDark
                        ? Color(red: 0.90, green: 0.92, blue: 0.98)
                        : Color(red: 0.14, green: 0.16, blue: 0.24)
                    let softLavender: Color = isDark
                        ? Color(red: 0.67, green: 0.66, blue: 0.93)
                        : Color(red: 0.38, green: 0.35, blue: 0.69)
                    let brightLavender: Color = isDark
                        ? Color(red: 0.80, green: 0.66, blue: 0.96)
                        : Color(red: 0.50, green: 0.31, blue: 0.68)

                    let neutralGlyphs = CodySidebarAsciiField.glyphPalette.map {
                        context.resolve(Text($0).font(font).foregroundColor(neutralColor))
                    }
                    let softLavenderGlyphs = CodySidebarAsciiField.glyphPalette.map {
                        context.resolve(Text($0).font(boldFont).foregroundColor(softLavender))
                    }
                    let brightLavenderGlyphs = CodySidebarAsciiField.glyphPalette.map {
                        context.resolve(Text($0).font(boldFont).foregroundColor(brightLavender))
                    }
                    let precursorGlyphs = CodySidebarAsciiField.precursorPalette.map {
                        context.resolve(Text($0).font(font).foregroundColor(softLavender))
                    }

                    let schemeScale: Float = isDark ? 1.0 : 0.72
                    let time = Float(shimmerPhase.truncatingRemainder(dividingBy: 3600))

                    Self.drawCells(
                        in: &context,
                        cells: renderField.cells,
                        vis: vis,
                        reduceMotion: reduce,
                        animateShimmer: animateShimmer,
                        time: time,
                        schemeScale: schemeScale,
                        neutralGlyphs: neutralGlyphs,
                        softLavenderGlyphs: softLavenderGlyphs,
                        brightLavenderGlyphs: brightLavenderGlyphs,
                        precursorGlyphs: precursorGlyphs
                    )
                }
            }
            .onAppear { updateFieldIfNeeded(for: currentSize) }
            .onChange(of: currentSize) { newSize in updateFieldIfNeeded(for: newSize) }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private static func drawCells(
        in context: inout GraphicsContext,
        cells: [CodySidebarAsciiField.Cell],
        vis: Float,
        reduceMotion: Bool,
        animateShimmer: Bool,
        time: Float,
        schemeScale: Float,
        neutralGlyphs: [GraphicsContext.ResolvedText],
        softLavenderGlyphs: [GraphicsContext.ResolvedText],
        brightLavenderGlyphs: [GraphicsContext.ResolvedText],
        precursorGlyphs: [GraphicsContext.ResolvedText]
    ) {
        let timeAngle: Float = time * 1.4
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
            var usePrecursorDuringShimmer = false
            if animateShimmer {
                let colPhase: Float = Float(cell.col) * 0.13
                let rowPhase: Float = Float(cell.row) * 0.085
                let seedPhase: Float = Float(cell.shimmerSeed) * 0.024
                let angle: Float = timeAngle + colPhase + rowPhase + seedPhase
                let wave: Float = sin(angle)
                shimmerMul = 0.88 + 0.16 * (wave * 0.5 + 0.5)
                if !cell.isCodeLady && cell.shimmerSeed < 14 && wave > 0.86 {
                    usePrecursorDuringShimmer = true
                }
            }

            let alpha = Double(cell.baseAlpha * revealAlpha * shimmerMul * schemeScale)
            guard alpha > 0.01 else { continue }

            let resolvedText: GraphicsContext.ResolvedText
            if !reduceMotion && resolveProgress < 0.58 {
                let stepIdx = resolveProgress < 0.26
                    ? Int(cell.precursorIndex % 2)
                    : Int(2 + (cell.precursorIndex % 2))
                resolvedText = precursorGlyphs[stepIdx]
            } else if usePrecursorDuringShimmer {
                resolvedText = precursorGlyphs[1]
            } else {
                let idx = Int(cell.glyphIndex)
                if cell.lavenderMix >= 0.70 {
                    resolvedText = brightLavenderGlyphs[idx]
                } else if cell.lavenderMix >= 0.30 {
                    resolvedText = softLavenderGlyphs[idx]
                } else {
                    resolvedText = neutralGlyphs[idx]
                }
            }

            context.opacity = alpha
            context.draw(resolvedText, at: CGPoint(x: cell.x, y: cell.y), anchor: .center)
        }
    }

    private func resolvedField(for size: CGSize) -> CodySidebarAsciiField? {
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
            field = CodySidebarAsciiField(size: size)
        }
    }
}
