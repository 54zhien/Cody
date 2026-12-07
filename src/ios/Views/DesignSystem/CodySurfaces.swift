import SwiftUI

struct CodySurfaceModifier: ViewModifier {
    var radius: CGFloat = CodyRadius.surface

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        content
            .background(shape.fill(CodyColors.bgElevatedPrimary))
            .clipShape(shape)
            .overlay {
                shape.strokeBorder(CodyColors.borderLight, lineWidth: CodySpacing.px)
                    .allowsHitTesting(false)
            }
    }
}

struct CodyAgentCardModifier: ViewModifier {
    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: CodyMetrics.AgentCard.cornerRadius, style: .continuous)
        content
            .padding(CodyMetrics.AgentCard.padding)
            .background(shape.fill(CodyColors.bgPrimary))
            .clipShape(shape)
            .overlay {
                shape.strokeBorder(CodyColors.borderLight, lineWidth: CodyMetrics.AgentCard.borderWidth)
                    .allowsHitTesting(false)
            }
    }
}

struct CodyPressableButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .modifier(CodyPressFeedback(
                isPressed: configuration.isPressed,
                isEnabled: isEnabled,
                reduceMotion: reduceMotion
            ))
    }
}

struct CodyPrimaryCapsuleButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: CodyRadius.pill, style: .continuous)
        configuration.label
            .foregroundStyle(CodyColors.interactivePrimaryLabel)
            .padding(.horizontal, CodySpacing.lg)
            .padding(.vertical, CodySpacing.smPlus)
            .frame(minWidth: CodyControlHeight.standard, minHeight: CodyControlHeight.standard)
            .background(shape.fill(CodyColors.interactivePrimaryBg))
            .clipShape(shape)
            .contentShape(shape)
            .modifier(CodyPressFeedback(
                isPressed: configuration.isPressed,
                isEnabled: isEnabled,
                reduceMotion: reduceMotion
            ))
    }
}

private struct CodyPressFeedback: ViewModifier {
    let isPressed: Bool
    let isEnabled: Bool
    let reduceMotion: Bool

    private var opacity: Double {
        guard isEnabled else { return CodyMotion.disabledOpacity }
        return isPressed ? CodyMotion.pressedOpacity : 1
    }

    func body(content: Content) -> some View {
        content
            .opacity(opacity)
            .animation(CodyMotion.resolved(.easeOut(duration: 0.12), reduceMotion: reduceMotion), value: isPressed)
    }
}

struct CodyListIconBadge: View {
    enum Outline {
        case roundedSquare, circle
    }

    let systemImage: String
    var tint: CodyCategoryTint? = nil
    var outline: Outline = .roundedSquare

    var body: some View {
        Group {
            switch outline {
            case .roundedSquare:
                badge(in: RoundedRectangle(cornerRadius: CodyRadius.md, style: .continuous))
            case .circle:
                badge(in: Circle())
            }
        }
        .accessibilityHidden(true)
    }

    private func badge<S: InsettableShape>(in shape: S) -> some View {
        CodyIconView(systemName: systemImage, size: 14, fallbackWeight: .semibold)
            .foregroundStyle(tint?.color ?? CodyColors.iconPrimary)
            .frame(width: CodyMetrics.Sidebar.iconSize, height: CodyMetrics.Sidebar.iconSize)
            .background(shape.fill(CodyColors.bgListIcon))
            .clipShape(shape)
            .overlay {
                shape.strokeBorder(CodyColors.borderListIcon, lineWidth: CodySpacing.px)
                    .allowsHitTesting(false)
            }
    }
}

struct CodyProgressBar: View {
    let progress: Double
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    init(progress: Double) {
        self.progress = progress
    }

    private var fraction: Double { progress.isNaN ? 0 : min(max(progress, 0), 1) }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: CodyMetrics.AgentCard.progressRadius, style: .continuous)
        GeometryReader { geometry in
            let fillWidth = fraction > 0
                ? max(CodyMetrics.AgentCard.progressHeight, geometry.size.width * CGFloat(fraction))
                : 0
            shape.fill(CodyColors.interactiveProgressFill)
                .frame(width: min(fillWidth, geometry.size.width), alignment: .leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                .animation(CodyMotion.resolved(CodyMotion.layout, reduceMotion: reduceMotion), value: fraction)
        }
        .frame(height: CodyMetrics.AgentCard.progressHeight)
        .background(shape.fill(CodyColors.bgProgressTrack))
        .background {
            if reduceTransparency {
                shape.fill(CodyColors.bgPrimary)
            }
        }
        .clipShape(shape)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Progress"))
        .accessibilityValue(Text(fraction, format: .percent.precision(.fractionLength(0))))
    }
}

/// Groups sibling `.glassEffect` surfaces inside Apple's `GlassEffectContainer`
/// so neighboring glass bulbs coalesce dynamically when dragged within `spacing`
/// while remaining cleanly separated at larger resting distances.
struct CodyLiquidGlassContainer<Content: View>: View {
    let spacing: CGFloat
    @ViewBuilder let content: () -> Content
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        if #available(iOS 26.0, *), !MacOS27GlassWorkaround.isActive, !reduceTransparency {
            GlassEffectContainer(spacing: spacing) {
                content()
            }
        } else {
            content()
        }
    }
}

/// Interactive rubber-band drag gesture for floating Liquid Glass elements.
/// Uses `@GestureState` so cancellation never strands a capsule off-center;
/// dragging closer than the enclosing container's `spacing` pulls a native
/// Liquid Glass bridge between adjacent shapes and springs back on release.
struct CodyLiquidGlassProximityDrag: ViewModifier {
    var maxHorizontal: CGFloat = 28
    var maxVertical: CGFloat = 24
    var response: Double = 0.28
    var dampingFraction: Double = 0.72

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @GestureState private var rawTranslation: CGSize = .zero

    private func clampedOffset(for translation: CGSize) -> CGSize {
        guard !reduceMotion else { return .zero }
        func rubber(_ value: CGFloat, limit: CGFloat) -> CGFloat {
            guard limit > 0 else { return 0 }
            let sign: CGFloat = value < 0 ? -1 : 1
            let damped = limit * (1 - exp(-abs(value) / max(limit * 1.15, 1)))
            return sign * damped
        }
        return CGSize(
            width: rubber(translation.width, limit: maxHorizontal),
            height: rubber(translation.height, limit: maxVertical)
        )
    }

    func body(content: Content) -> some View {
        let offset = clampedOffset(for: rawTranslation)
        let isDragging = offset != .zero
        content
            .offset(offset)
            .zIndex(isDragging ? 5 : 0)
            .animation(
                reduceMotion ? nil : .spring(response: response, dampingFraction: dampingFraction),
                value: offset
            )
            .simultaneousGesture(
                DragGesture(minimumDistance: 9)
                    .updating($rawTranslation) { value, state, _ in
                        state = value.translation
                    }
            )
    }
}

/// Shared floating Liquid Glass capsule/circle surface with clean fallback for
/// older OS versions and Reduce Transparency mode.
struct CodyFloatingGlassSurface<S: InsettableShape>: ViewModifier {
    let shape: S
    var tint: Color? = nil
    var interactive: Bool = true

    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        if #available(iOS 26.0, *), !MacOS27GlassWorkaround.isActive, !reduceTransparency {
            content
                .glassEffect(resolvedGlass, in: shape)
                .contentShape(shape)
        } else if reduceTransparency {
            content
                .background(tint ?? CodyColors.bgElevatedPrimary, in: shape)
                .overlay {
                    shape.strokeBorder(CodyColors.borderLight, lineWidth: CodySpacing.px)
                        .allowsHitTesting(false)
                }
                .contentShape(shape)
        } else {
            content
                .background(.ultraThinMaterial, in: shape)
                .overlay {
                    if let tint {
                        shape.fill(tint.opacity(colorScheme == .dark ? 0.24 : 0.18))
                            .allowsHitTesting(false)
                    }
                }
                .overlay {
                    shape.strokeBorder(
                        colorScheme == .dark ? Color.white.opacity(0.16) : Color.black.opacity(0.10),
                        lineWidth: CodySpacing.px
                    )
                    .allowsHitTesting(false)
                }
                .shadow(color: .black.opacity(colorScheme == .dark ? 0.28 : 0.12), radius: 8, y: 2)
                .contentShape(shape)
        }
    }

    @available(iOS 26.0, *)
    private var resolvedGlass: Glass {
        let base: Glass = tint.map { Glass.regular.tint($0) } ?? .regular
        return interactive ? base.interactive() : base
    }
}
