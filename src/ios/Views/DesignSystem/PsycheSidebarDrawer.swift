import SwiftUI
import UIKit

struct PsycheSidebarDrawer<Content: View, Drawer: View>: View {
    @Binding private var isOpen: Bool
    private let edgeDragEnabled: Bool
    private let canStartEdgeDrag: () -> Bool
    private let content: Content
    private let drawer: Drawer

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    // The visual modifiers subscribe to progress. The list and backdrop hosts
    // keep their identity through the drag and settle.
    @State private var motion = PsycheSidebarMotion()
    @State private var dragStart: CGFloat?
    @State private var hasMountedDrawer = false

    init(
        isOpen: Binding<Bool>, edgeDragEnabled: Bool,
        canStartEdgeDrag: @escaping () -> Bool,
        @ViewBuilder content: () -> Content, @ViewBuilder drawer: () -> Drawer
    ) {
        _isOpen = isOpen
        self.edgeDragEnabled = edgeDragEnabled
        self.canStartEdgeDrag = canStartEdgeDrag
        self.content = content()
        self.drawer = drawer()
    }

    var body: some View {
        GeometryReader { geometry in
            let travelWidth = max(1, min(geometry.size.width * 0.88, 380))

            PsycheSidebarPresentation(
                motion: motion,
                content: content.environment(\.psycheSidebarMotion, motion),
                drawer: drawer.environment(\.psycheSidebarMotion, motion),
                isOpen: isOpen,
                isDragging: dragStart != nil,
                hasMountedDrawer: hasMountedDrawer || isOpen,
                travelWidth: travelWidth,
                onBackdropTap: { settle(open: false) }
            )
            .background {
                PsycheSidebarPanSurface(
                    isOpen: isOpen,
                    canOpen: { edgeDragEnabled && canStartEdgeDrag() },
                    onEligibleEdgeTouch: prepareDrawer,
                    onBegin: {
                        motion.interrupt()
                        if isOpen { motion.hideActions() }
                        dragStart = motion.visibility
                        prepareDrawer()
                    },
                    onMove: { translation in
                        if let dragStart {
                            motion.drag(to: dragStart + translation / travelWidth)
                        }
                    },
                    onEnd: { velocity, cancelled in
                        guard dragStart != nil else { return }
                        motion.finishDrag()
                        let open: Bool
                        if cancelled { open = isOpen }
                        else if velocity >= 620 { open = true }
                        else if velocity <= -620 { open = false }
                        else { open = motion.progress >= 0.5 }
                        settle(open: open)
                    }
                )
                .accessibilityHidden(true)
            }
        }
        .onAppear {
            if isOpen { hasMountedDrawer = true }
            motion.synchronize(open: isOpen)
        }
        .onChange(of: isOpen) { open in
            if open { hasMountedDrawer = true }
            dragStart = nil
            motion.settle(open: open, immediate: reduceMotion)
        }
        .onDisappear {
            dragStart = nil
            motion.interrupt()
        }
    }

    private func prepareDrawer() {
        // Give the first List and blur layout a head start before the pan
        // crosses UIKit's recognition threshold.
        if !hasMountedDrawer { hasMountedDrawer = true }
    }

    private func settle(open: Bool) {
        dragStart = nil
        motion.settle(open: open, immediate: reduceMotion)
        if isOpen != open {
            isOpen = open
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        }
    }
}

private struct PsycheSidebarPresentation<Content: View, Drawer: View>: View {
    let motion: PsycheSidebarMotion
    let content: Content
    let drawer: Drawer
    let isOpen: Bool
    let isDragging: Bool
    let hasMountedDrawer: Bool
    let travelWidth: CGFloat
    let onBackdropTap: () -> Void

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    private var backdropRadius: CGFloat {
        guard horizontalSizeClass == .compact else { return 32 }
        return verticalSizeClass == .compact ? 5.5 : 10
    }

    var body: some View {
        ZStack(alignment: .leading) {
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .modifier(PsycheSidebarConversationMotion(motion: motion, isOpen: isOpen, isDragging: isDragging))

            if hasMountedDrawer {
                backdrop
                    .modifier(PsycheSidebarBackdropMotion(
                        motion: motion, isOpen: isOpen, isDragging: isDragging, onTap: onBackdropTap
                    ))

                drawer
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    .modifier(PsycheSidebarPanelMotion(motion: motion, travelWidth: travelWidth))
                    .allowsHitTesting(isOpen && !isDragging)
                    .accessibilityHidden(!isOpen)
                    .accessibilityAddTraits(.isModal)
                    .zIndex(1)
            }
        }
        .background { PsycheColors.bgCanvas.ignoresSafeArea() }
    }

    @ViewBuilder
    private var backdrop: some View {
        if reduceTransparency {
            PsycheColors.bgPrimary
                .modifier(PsycheSidebarBackdropOpacity(motion: motion))
        } else {
            ZStack {
                ZStack {
                    PsycheSidebarBlurSurface(radius: backdropRadius)
                        .id(backdropRadius)
                    LinearGradient(
                        stops: [
                            .init(color: colorScheme == .dark ? .black.opacity(0.42) : .white.opacity(0.38), location: 0),
                            .init(color: colorScheme == .dark ? .black.opacity(0.24) : .white.opacity(0.18), location: 0.78),
                            .init(color: .clear, location: 1)
                        ],
                        startPoint: .leading, endPoint: .trailing
                    )
                    LinearGradient(
                        stops: [
                            .init(color: .clear, location: 0.80),
                            .init(color: PsycheColors.bgCanvas.opacity(0.06), location: 0.95),
                            .init(color: .clear, location: 1)
                        ],
                        startPoint: .leading, endPoint: .trailing
                    )
                }
                .modifier(PsycheSidebarBackdropOpacity(motion: motion))

                PsycheSidebarAsciiMotionLayer(motion: motion, isOpen: isOpen, isDragging: isDragging)
            }
        }
    }
}

private struct PsycheSidebarConversationMotion: ViewModifier {
    @ObservedObject var motion: PsycheSidebarMotion
    let isOpen: Bool
    let isDragging: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    func body(content: Content) -> some View {
        let visibility = motion.visibility
        let showingDrawer = isOpen || visibility > 0
        let blurBleed = PsycheDisplayGeometry.bottomSafeAreaInset + 16
        return content
            // Keep the exposed right edge aligned as the conversation recedes.
            .scaleEffect(reduceMotion ? 1 : 1 - visibility * 0.05, anchor: UnitPoint(x: 1, y: 0))
            // Expand the blur canvas past the bottom safe area so negative-inset
            // composer overhangs are not clipped along the safe-area edge while blurred.
            .padding(.bottom, blurBleed)
            .blur(radius: reduceTransparency ? 0 : visibility * 8)
            .padding(.bottom, -blurBleed)
            .allowsHitTesting(!showingDrawer && !isDragging)
            .accessibilityHidden(showingDrawer)
    }
}

private struct PsycheSidebarBackdropMotion: ViewModifier {
    @ObservedObject var motion: PsycheSidebarMotion
    let isOpen: Bool
    let isDragging: Bool
    let onTap: () -> Void

    func body(content: Content) -> some View {
        content
            .ignoresSafeArea()
            .contentShape(Rectangle())
            .onTapGesture(perform: onTap)
            .allowsHitTesting((isOpen || motion.visibility > 0) && !isDragging)
            .accessibilityHidden(true)
    }
}

private struct PsycheSidebarBackdropOpacity: ViewModifier {
    @ObservedObject var motion: PsycheSidebarMotion

    func body(content: Content) -> some View {
        content.opacity(motion.visibility)
    }
}

private struct PsycheSidebarAsciiMotionLayer: View {
    @ObservedObject var motion: PsycheSidebarMotion
    let isOpen: Bool
    let isDragging: Bool

    var body: some View {
        PsycheSidebarAsciiBackdrop(visibility: motion.visibility, isOpen: isOpen, isDragging: isDragging)
    }
}

private struct PsycheSidebarMotionKey: EnvironmentKey {
    static let defaultValue: PsycheSidebarMotion? = nil
}

private extension EnvironmentValues {
    var psycheSidebarMotion: PsycheSidebarMotion? {
        get { self[PsycheSidebarMotionKey.self] }
        set { self[PsycheSidebarMotionKey.self] = newValue }
    }
}

struct DrawerComposerVisibility: ViewModifier {
    @Environment(\.psycheSidebarMotion) private var motion

    @ViewBuilder func body(content: Content) -> some View {
        if let motion {
            content.modifier(Fade(motion: motion))
        } else {
            content
        }
    }

    private struct Fade: ViewModifier {
        @ObservedObject var motion: PsycheSidebarMotion

        func body(content: Content) -> some View {
            content.opacity(1 - Double(motion.visibility))
        }
    }
}

struct DrawerActionsVisibility: ViewModifier {
    @Environment(\.psycheSidebarMotion) private var motion
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @ViewBuilder func body(content: Content) -> some View {
        if let motion {
            content.modifier(Fade(motion: motion, reduceMotion: reduceMotion))
        } else {
            content
        }
    }

    private struct Fade: ViewModifier {
        @ObservedObject var motion: PsycheSidebarMotion
        let reduceMotion: Bool

        func body(content: Content) -> some View {
            PsycheLiquidGlassContainer(spacing: 10) {
                if motion.actionsVisible {
                    content
                        .transition(reduceMotion ? .identity : .opacity)
                }
            }
            .frame(maxWidth: .infinity)
            .allowsHitTesting(motion.actionsVisible)
            .accessibilityHidden(!motion.actionsVisible)
            .animation(
                reduceMotion ? nil : .spring(response: 0.34, dampingFraction: 0.86),
                value: motion.actionsVisible
            )
        }
    }
}

private struct PsycheSidebarPanelMotion: ViewModifier {
    @ObservedObject var motion: PsycheSidebarMotion
    let travelWidth: CGFloat

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .offset(x: reduceMotion ? 0 : (motion.progress - 1) * travelWidth * 2 / 3)
            .opacity(motion.visibility)
    }
}

private struct PsycheSidebarBlurSurface: UIViewRepresentable {
    let radius: CGFloat

    func makeUIView(context: Context) -> PsycheVariableBlurView {
        PsycheVariableBlurView(radius: radius, ramp: .sidebar)
    }

    func updateUIView(_ view: PsycheVariableBlurView, context: Context) {}
}

/// Drives the same displayed progress for the panel and its backdrop. Dragging
/// can interrupt a settling frame, so the next gesture starts where it was drawn.
@MainActor
fileprivate final class PsycheSidebarMotion: NSObject, ObservableObject {
    @Published private(set) var progress: CGFloat = 0
    @Published private(set) var actionsVisible = false
    var visibility: CGFloat { min(1, max(0, progress)) }
    private var displayLink: CADisplayLink?
    private var isTracking = false
    private var pendingDrag: CGFloat?
    private var springStartTime: CFTimeInterval = 0
    private var start: CGFloat = 0
    private var target: CGFloat = 0
    private let openSettleDuration: CFTimeInterval = 0.30
    private let closeSettleDuration: CFTimeInterval = 0.38
    private var activeSettleDuration: CFTimeInterval {
        target < start ? closeSettleDuration : openSettleDuration
    }

    func synchronize(open: Bool) {
        interrupt()
        updateProgress(open ? 1 : 0)
        setActionsVisible(open)
    }

    func hideActions() {
        setActionsVisible(false)
    }

    func drag(to rawProgress: CGFloat) {
        let boundary = min(1, max(0, rawProgress))
        let excess = rawProgress - boundary
        let sample = boundary + excess * 0.10 / (0.25 + abs(excess))
        if sample < 0.999 { setActionsVisible(false) }
        if isTracking {
            pendingDrag = sample
        } else {
            isTracking = true
            updateProgress(sample)
            startDisplayLink()
        }
    }

    func finishDrag() {
        guard isTracking else { return }
        if let pendingDrag { updateProgress(pendingDrag) }
        interrupt()
    }

    private func updateProgress(_ value: CGFloat) {
        if progress != value { progress = value }
    }

    private func setActionsVisible(_ visible: Bool) {
        if actionsVisible != visible { actionsVisible = visible }
    }

    func interrupt() {
        displayLink?.invalidate()
        displayLink = nil
        isTracking = false
        pendingDrag = nil
    }

    func settle(open: Bool, immediate: Bool) {
        finishDrag()
        if !open { setActionsVisible(false) }
        let destination: CGFloat = open ? 1 : 0
        if immediate || abs(progress - destination) < 0.001 {
            synchronize(open: open)
            return
        }
        guard displayLink == nil || target != destination else { return }
        interrupt()
        start = progress
        target = destination
        springStartTime = CACurrentMediaTime()
        startDisplayLink()
    }

    private func startDisplayLink() {
        let link = CADisplayLink(target: self, selector: #selector(advance(_:)))
        link.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120)
        link.add(to: .main, forMode: .common)
        displayLink = link
    }

    @objc private func advance(_ link: CADisplayLink) {
        if isTracking {
            if let pendingDrag {
                updateProgress(pendingDrag)
                self.pendingDrag = nil
            }
            return
        }
        let duration = activeSettleDuration
        let elapsed = max(0, link.targetTimestamp - springStartTime)
        guard elapsed < duration else {
            updateProgress(target)
            setActionsVisible(target >= 1)
            interrupt()
            return
        }
        // Critically damped, scaled to the active open/close duration.
        let phase = elapsed * (9.4248 / duration)
        updateProgress(target + (start - target) * CGFloat((1 + phase) * exp(-phase)))
    }
}

private struct PsycheSidebarPanSurface: UIViewRepresentable {
    let isOpen: Bool
    let canOpen: () -> Bool
    let onEligibleEdgeTouch: () -> Void
    let onBegin: () -> Void
    let onMove: (CGFloat) -> Void
    let onEnd: (CGFloat, Bool) -> Void

    func makeUIView(context: Context) -> PanSurface {
        let view = PanSurface()
        view.isUserInteractionEnabled = false
        return view
    }

    func updateUIView(_ view: PanSurface, context: Context) {
        view.configuration = self
    }

    static func dismantleUIView(_ view: PanSurface, coordinator: ()) {
        view.detach()
    }

    final class PanSurface: UIView, UIGestureRecognizerDelegate {
        var configuration: PsycheSidebarPanSurface?
        private weak var gestureHost: UIView?
        private lazy var pan = UIPanGestureRecognizer(target: self, action: #selector(handle(_:)))

        override func didMoveToWindow() {
            super.didMoveToWindow()
            guard window != nil else {
                detach()
                return
            }
            guard gestureHost == nil, let host = hostingView() else { return }
            pan.maximumNumberOfTouches = 1
            pan.delegate = self
            host.addGestureRecognizer(pan)
            gestureHost = host
        }

        func detach() {
            gestureHost?.removeGestureRecognizer(pan)
            gestureHost = nil
        }

        private func hostingView() -> UIView? {
            // Attach to the containing UIKit surface so changing SwiftUI
            // opacity or mounting the drawer cannot replace an active pan.
            var responder: UIResponder? = next
            while let current = responder {
                if let controller = current as? UIViewController { return controller.view }
                responder = current.next
            }
            return superview
        }

        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
            guard gestureRecognizer === pan, let configuration else { return false }
            let origin = touch.location(in: self)
            guard bounds.contains(origin) else { return false }
            if configuration.isOpen { return true }
            guard origin.x < 24, origin.y >= 72, origin.y <= bounds.height - 110,
                  configuration.canOpen() else { return false }
            configuration.onEligibleEdgeTouch()
            return true
        }

        override func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
            guard gestureRecognizer === pan else { return true }
            guard let configuration else { return false }
            let velocity = pan.velocity(in: self)
            guard abs(velocity.x) > abs(velocity.y) else { return false }
            if configuration.isOpen { return velocity.x < 0 }
            return configuration.canOpen() && velocity.x > 0
        }

        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer,
                               shouldBeRequiredToFailBy other: UIGestureRecognizer) -> Bool {
            // Let the direction test resolve before an eligible sidebar swipe
            // can be claimed by a vertical scroll view's own pan.
            guard gestureRecognizer === pan, let host = gestureHost,
                  let scrollView = other.view as? UIScrollView, other === scrollView.panGestureRecognizer,
                  scrollView.isDescendant(of: host) else { return false }
            let verticalInset = scrollView.adjustedContentInset.top + scrollView.adjustedContentInset.bottom
            return scrollView.alwaysBounceVertical || scrollView.contentSize.height + verticalInset > scrollView.bounds.height
        }

        @objc private func handle(_ recognizer: UIPanGestureRecognizer) {
            guard let configuration else { return }
            switch recognizer.state {
            case .began:
                configuration.onBegin()
                configuration.onMove(recognizer.translation(in: self).x)
            case .changed:
                configuration.onMove(recognizer.translation(in: self).x)
            case .ended:
                configuration.onMove(recognizer.translation(in: self).x)
                configuration.onEnd(recognizer.velocity(in: self).x, false)
            case .cancelled, .failed:
                configuration.onEnd(0, true)
            default:
                break
            }
        }
    }
}
