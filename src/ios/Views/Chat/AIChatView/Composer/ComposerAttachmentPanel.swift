import Combine
import SwiftUI
import UIKit

enum ComposerAttachmentAction: CaseIterable, Hashable {
    case camera, photos, files, commands

    var title: String {
        switch self {
        case .camera: AppLocalized("Take Photo")
        case .photos: AppLocalized("Choose Photos & Videos")
        case .files: AppLocalized("Add File")
        case .commands: AppLocalized("Command")
        }
    }

    var icon: CodyIcon {
        switch self {
        case .camera: .camera
        case .photos: .photos
        case .files: .doc
        case .commands: .command
        }
    }
}

/// Adapts Zen's ComposerKeyboardMenuSession to Cody's existing focus binding
/// and retains the occupied input region until UIKit finishes the handoff.
@MainActor
final class ComposerAttachmentPanel: NSObject, ObservableObject {
    @Published private(set) var keyboardReservation: CGFloat = 0
    @Published private(set) var hidesFloatingSource = false
    @Published private(set) var keyboardGlyphExpanded = false
    @Published private(set) var keyboardVisible = false

    weak var sourceView: UIView?
    weak var surfaceView: UIView?
    private weak var glyphView: UIImageView?

    private enum Phase { case idle, hidingKeyboard, menu, closingMenu, restoringKeyboard }
    private var phase = Phase.idle
    private var presenter: ComposerAttachmentPresenter?
    private var focus: Binding<Bool>?
    private var onAction: ((ComposerAttachmentAction) -> Void)?
    private var keyboardFrame = CGRect.null
    private var keyboardTiming: (time: CFTimeInterval, duration: TimeInterval, curve: UIView.AnimationCurve)?
    private var returnsToKeyboard = false
    private var watchdog: Task<Void, Never>?

    override init() {
        super.init()
        let center = NotificationCenter.default
        center.addObserver(self, selector: #selector(keyboardWillChange(_:)),
                           name: UIResponder.keyboardWillChangeFrameNotification, object: nil)
        center.addObserver(self, selector: #selector(keyboardDidHide(_:)),
                           name: UIResponder.keyboardDidHideNotification, object: nil)
        center.addObserver(self, selector: #selector(keyboardDidShow(_:)),
                           name: UIResponder.keyboardDidShowNotification, object: nil)
        center.addObserver(self, selector: #selector(applicationWillResignActive(_:)),
                           name: UIApplication.willResignActiveNotification, object: nil)
    }

    deinit { NotificationCenter.default.removeObserver(self) }

    var raisedAnimation: Animation {
        guard let timing = keyboardTiming, CACurrentMediaTime() - timing.time < 0.12 else {
            return .easeInOut(duration: 0.25)
        }
        // Same UIKit-to-SwiftUI curve mapping as Zen's ComposerInputAnimation.
        switch timing.curve {
        case .easeIn: return .easeIn(duration: timing.duration)
        case .easeOut: return .easeOut(duration: timing.duration)
        case .linear: return .linear(duration: timing.duration)
        case .easeInOut: return .easeInOut(duration: timing.duration)
        @unknown default: return .easeInOut(duration: timing.duration)
        }
    }

    func toggle(focus: Binding<Bool>, onAction: @escaping (ComposerAttachmentAction) -> Void) {
        if phase == .hidingKeyboard {
            returnsToKeyboard = true
            setKeyboardMenuGlyph(false, animated: true)
            return
        }
        if phase == .menu {
            close(restoringKeyboard: keyboardReservation > 0)
            return
        }
        guard phase == .idle, let sourceView, let window = sourceView.window else { return }
        self.focus = focus
        self.onAction = onAction
        UIImpactFeedbackGenerator(style: .light).impactOccurred()

        let physicalKeyboardHeight: CGFloat
        if keyboardFrame.isNull || KeyboardDockRules.isUndocked(keyboardFrame: keyboardFrame, screenBounds: window.screen.bounds) {
            physicalKeyboardHeight = 0
        } else {
            let overlap = window.bounds.intersection(window.convert(keyboardFrame, from: window.screen.coordinateSpace))
            physicalKeyboardHeight = overlap.isNull ? 0 : overlap.height
        }
        let safeBottom = window.safeAreaInsets.bottom
        // The short shortcut bar of a hardware keyboard can't hold the sheet.
        if focus.wrappedValue, physicalKeyboardHeight - safeBottom >= KeyboardDockRules.minFloatingHeight {
            phase = .hidingKeyboard
            keyboardReservation = physicalKeyboardHeight - safeBottom
            setKeyboardMenuGlyph(true, animated: true)
            Task { @MainActor [weak self, weak window] in
                await Task.yield()
                guard let self, self.phase == .hidingKeyboard, let window else { return }
                guard self.sourceView?.window === window else { self.cancel(); return }
                self.focus?.wrappedValue = false
                let didResign = window.endEditing(true)
                if !didResign && self.keyboardFrame.isNull {
                    self.keyboardDidFinishHiding()
                } else {
                    self.armWatchdog()
                }
            }
        } else {
            reveal(keyboardHeight: nil)
        }
    }

    func cancel() {
        guard phase != .idle else { return }
        presenter?.removeFromWindow()
        finish()
    }

    func detach(_ view: UIView, isSurface: Bool) {
        if isSurface {
            if surfaceView === view { surfaceView = nil }
            return
        }
        guard sourceView === view else { return }
        sourceView = nil
        cancel()
    }

    @objc private func applicationWillResignActive(_ notification: Notification) { cancel() }

    @objc private func keyboardWillChange(_ notification: Notification) {
        guard belongsToWindow(notification),
              let window = sourceView?.window,
              let frame = notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else { return }
        keyboardFrame = frame
        if let duration = notification.userInfo?[UIResponder.keyboardAnimationDurationUserInfoKey] as? NSNumber,
           let curve = notification.userInfo?[UIResponder.keyboardAnimationCurveUserInfoKey] as? NSNumber {
            keyboardTiming = (CACurrentMediaTime(), duration.doubleValue,
                              UIView.AnimationCurve(rawValue: curve.intValue) ?? .easeInOut)
        }
        let overlap = window.bounds.intersection(window.convert(frame, from: window.screen.coordinateSpace))
        let visible = !overlap.isNull && overlap.height > window.safeAreaInsets.bottom
        if keyboardVisible != visible { keyboardVisible = visible }
    }

    @objc private func keyboardDidHide(_ notification: Notification) {
        guard belongsToWindow(notification) else { return }
        keyboardFrame = .null
        guard phase == .hidingKeyboard else { return }
        Task { @MainActor [weak self] in
            await Task.yield()
            self?.keyboardDidFinishHiding()
        }
    }

    @objc private func keyboardDidShow(_ notification: Notification) {
        if phase == .restoringKeyboard, belongsToWindow(notification) { finish() }
    }

    private func belongsToWindow(_ notification: Notification) -> Bool {
        guard let window = sourceView?.window, window.isKeyWindow else { return false }
        if let screen = notification.object as? UIScreen, screen !== window.screen { return false }
        if let local = notification.userInfo?[UIResponder.keyboardIsLocalUserInfoKey] as? NSNumber {
            return local.boolValue
        }
        return true
    }

    private func keyboardDidFinishHiding() {
        guard phase == .hidingKeyboard, let window = sourceView?.window else { return }
        watchdog?.cancel()
        if returnsToKeyboard {
            restoreKeyboard()
        } else {
            reveal(keyboardHeight: keyboardReservation + window.safeAreaInsets.bottom)
        }
    }

    private func reveal(keyboardHeight: CGFloat?) {
        guard let sourceView, let window = sourceView.window else { cancel(); return }
        let overlay = ComposerAttachmentPresenter(source: sourceView, surface: surfaceView, keyboardHeight: keyboardHeight,
            onSelect: { [weak self] in self?.select($0) },
            onOutside: { [weak self] restore in self?.close(restoringKeyboard: restore) },
            onInvalidated: { [weak self] in self?.cancel() })
        phase = .menu
        presenter = overlay
        hidesFloatingSource = keyboardHeight == nil
        overlay.show(in: window)
    }

    private func select(_ action: ComposerAttachmentAction) {
        let callback = onAction
        let shouldRestore = action == .commands && keyboardReservation > 0
        close(restoringKeyboard: shouldRestore) { callback?(action) }
    }

    private func close(restoringKeyboard: Bool, completion: (() -> Void)? = nil) {
        guard phase == .menu, let presenter else { return }
        phase = .closingMenu
        setKeyboardMenuGlyph(false, animated: true)
        if !restoringKeyboard, keyboardReservation > 0 {
            withAnimation(UIAccessibility.isReduceMotionEnabled ? nil : .easeIn(duration: 0.23)) {
                keyboardReservation = 0
            }
        }
        presenter.dismiss { [weak self] in
            guard let self, self.phase == .closingMenu else { return }
            self.presenter = nil
            if restoringKeyboard { self.restoreKeyboard() }
            else { self.finish() }
            completion?()
        }
    }

    private func restoreKeyboard() {
        phase = .restoringKeyboard
        guard let focus, sourceView?.window != nil else { finish(); return }
        focus.wrappedValue = true
        armWatchdog()
    }

    private func armWatchdog() {
        watchdog?.cancel()
        watchdog = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(650))
            guard !Task.isCancelled, let self else { return }
            if self.phase == .hidingKeyboard,
               let window = self.sourceView?.window,
               window.keyboardLayoutGuide.layoutFrame.height <= window.safeAreaInsets.bottom + 1 {
                self.keyboardDidFinishHiding()
            } else {
                self.cancel()
            }
        }
    }

    private func finish() {
        watchdog?.cancel()
        watchdog = nil
        presenter = nil
        phase = .idle
        focus = nil
        onAction = nil
        returnsToKeyboard = false
        keyboardReservation = 0
        hidesFloatingSource = false
        setKeyboardMenuGlyph(false, animated: false)
    }

    func attachGlyph(_ view: UIImageView) {
        guard glyphView !== view else { return }
        glyphView = view
        view.transform = keyboardGlyphExpanded ? CGAffineTransform(rotationAngle: .pi / 4) : .identity
    }

    // Zen's ComposerHostView.setKeyboardMenuGlyph. This follows the tap, even
    // while the session is still holding space for the outgoing keyboard.
    private func setKeyboardMenuGlyph(_ expanded: Bool, animated: Bool) {
        guard keyboardGlyphExpanded != expanded else { return }
        keyboardGlyphExpanded = expanded
        UIView.animate(withDuration: animated && !UIAccessibility.isReduceMotionEnabled ? 0.25 : 0,
                       delay: 0, options: [.beginFromCurrentState, .allowUserInteraction]) {
            self.glyphView?.transform = expanded ? CGAffineTransform(rotationAngle: .pi / 4) : .identity
        }
    }
}

struct ComposerAttachmentGlyph: UIViewRepresentable {
    let panel: ComposerAttachmentPanel

    func makeUIView(context: Context) -> UIImageView {
        let view = UIImageView(image: CodyIcon.plus.uiImage(pointSize: 25)?.withRenderingMode(.alwaysTemplate))
        view.contentMode = .scaleAspectFit
        view.isUserInteractionEnabled = false
        view.isAccessibilityElement = false
        return view
    }

    func updateUIView(_ view: UIImageView, context: Context) {
        view.tintColor = CodyUIColors.iconPrimary
        panel.attachGlyph(view)
    }
}

struct ComposerAttachmentAnchor: UIViewRepresentable {
    let panel: ComposerAttachmentPanel
    var isSurface = false

    func makeUIView(context: Context) -> Anchor {
        let view = Anchor()
        view.panel = panel
        view.isSurface = isSurface
        view.isUserInteractionEnabled = false
        view.accessibilityElementsHidden = true
        return view
    }

    func updateUIView(_ view: Anchor, context: Context) {
        view.register()
    }

    static func dismantleUIView(_ view: Anchor, coordinator: ()) {
        view.release(dismantled: true)
    }

    final class Anchor: UIView {
        weak var panel: ComposerAttachmentPanel?
        var isSurface = false

        override func didMoveToWindow() {
            super.didMoveToWindow()
            if window == nil { release() }
            else { register() }
        }

        func register() {
            if isSurface { panel?.surfaceView = self }
            else { panel?.sourceView = self }
        }

        func release(dismantled: Bool = false) {
            Task { @MainActor [self, weak panel = panel] in
                guard dismantled || window == nil else { return }
                panel?.detach(self, isSurface: isSurface)
            }
        }
    }
}

/// The same-window panel, fixed content canvas and animation endpoints come
/// from Zen's ComposerMenuPanel and its floating/keyboard presenters.
@MainActor
private final class ComposerAttachmentPresenter: UIViewController {
    private weak var source: UIView?
    private weak var surface: UIView?
    private let keyboardHeight: CGFloat?
    private let onSelect: (ComposerAttachmentAction) -> Void
    private let onOutside: (Bool) -> Void
    private let onInvalidated: () -> Void
    private let outside = UIControl()
    private let glass = UIVisualEffectView(effect: nil)
    private let sourceIcon = UIImageView()
    private var material: UIVisualEffect?
    private var host: UIHostingController<ComposerAttachmentRows>?
    private var animator: UIViewPropertyAnimator?
    private var panelFrame = CGRect.zero
    private var contentSize = CGSize.zero
    private var openedRadius: CGFloat = 0
    private var windowSize = CGSize.zero

    init(source: UIView, surface: UIView?, keyboardHeight: CGFloat?,
         onSelect: @escaping (ComposerAttachmentAction) -> Void, onOutside: @escaping (Bool) -> Void,
         onInvalidated: @escaping () -> Void) {
        self.source = source
        self.surface = surface
        self.keyboardHeight = keyboardHeight
        self.onSelect = onSelect
        self.onOutside = onOutside
        self.onInvalidated = onInvalidated
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func loadView() {
        let overlay = ComposerAttachmentOverlay()
        if keyboardHeight != nil {
            overlay.source = source
            overlay.passthroughControl = outside
        }
        overlay.onEscape = { [weak self] in self?.onOutside(false) }
        overlay.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        overlay.accessibilityViewIsModal = true
        view = overlay
        outside.accessibilityElementsHidden = true
        outside.addTarget(self, action: #selector(outsideTapped(_:event:)), for: .touchUpInside)
        view.addSubview(outside)
        view.addSubview(glass)
        glass.clipsToBounds = true
        glass.contentView.clipsToBounds = true
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        outside.frame = view.bounds
        if view.window != nil, view.bounds.size != windowSize {
            Task { @MainActor [weak self] in self?.onInvalidated() }
        }
    }

    @objc private func outsideTapped(_ control: UIControl, event: UIEvent?) {
        let restore: Bool
        if keyboardHeight != nil, let surface, let touch = event?.allTouches?.first {
            restore = surface.bounds.contains(touch.location(in: surface))
        } else {
            restore = false
        }
        onOutside(restore)
    }

    func show(in window: UIWindow) {
        loadViewIfNeeded()
        view.frame = window.bounds
        windowSize = window.bounds.size
        overrideUserInterfaceStyle = source?.traitCollection.userInterfaceStyle ?? .unspecified
        let screenRadius = CodyDisplayGeometry.displayCornerRadius
        let inset = keyboardHeight == nil ? min(8, screenRadius) : 6
        let keyboardSheet = keyboardHeight != nil
        let availableWidth = max(1, window.bounds.width - 2 * inset)
        let width = keyboardSheet ? availableWidth : min(availableWidth,
            UIFontMetrics(forTextStyle: .body).scaledValue(for: 300, compatibleWith: source?.traitCollection))
        let availableHeight = max(1, window.bounds.height - window.safeAreaInsets.top - inset)
        let maxHeight = keyboardHeight.map { min(availableHeight, max(1, $0 - inset)) }
            ?? min(availableHeight, window.bounds.height * 0.65)
        let maximum = CGSize(width: width, height: maxHeight)
        openedRadius = max(0, screenRadius - inset)

        if UIAccessibility.isReduceTransparencyEnabled {
            glass.backgroundColor = .systemBackground
        } else if #available(iOS 26.0, *), !MacOS27GlassWorkaround.isActive {
            material = UIGlassEffect(style: .regular)
        } else {
            material = UIBlurEffect(style: .systemMaterial)
        }

        let content = UIHostingController(rootView: ComposerAttachmentRows(
            maximum: maximum, keyboardSheet: keyboardSheet, radius: openedRadius, onSelect: onSelect))
        host = content
        if #available(iOS 16.4, *) { content.safeAreaRegions = [] }
        content.view.backgroundColor = .clear
        addChild(content)
        glass.contentView.addSubview(content.view)
        content.didMove(toParent: self)
        contentSize = CGSize(width: width, height: keyboardSheet ? maxHeight :
            min(maxHeight, ceil(content.sizeThatFits(in: maximum).height)))
        panelFrame = CGRect(x: inset, y: window.bounds.height - inset - contentSize.height,
                            width: width, height: contentSize.height)
        beginAppearanceTransition(true, animated: false)
        window.addSubview(view)
        endAppearanceTransition()
        glass.isUserInteractionEnabled = false

        if keyboardSheet {
            glass.effect = material
            place(panelFrame.offsetBy(dx: 0, dy: keyboardHeight ?? 0), radius: openedRadius)
            animate(duration: 0.28, timing: UICubicTimingParameters(animationCurve: .easeOut)) {
                self.place(self.panelFrame, radius: self.openedRadius)
            } completion: { [weak self] in self?.didReveal() }
        } else {
            let origin = sourceFrame
            let radius = min(origin.width, origin.height) / 2
            place(origin, radius: radius, alpha: 0, scale: contentScale(fitting: origin))
            sourceIcon.image = CodyIcon.plus.uiImage(pointSize: 25)
            sourceIcon.tintColor = .label
            sourceIcon.contentMode = .center
            sourceIcon.frame = origin
            sourceIcon.isUserInteractionEnabled = false
            sourceIcon.accessibilityElementsHidden = true
            view.addSubview(sourceIcon)
            animate(duration: 0.44, timing: UISpringTimingParameters(dampingRatio: 0.72)) {
                self.glass.effect = self.material
                self.place(self.panelFrame, radius: self.openedRadius)
                self.sourceIcon.frame = origin.offsetBy(dx: origin.width / 2, dy: -origin.height / 2)
                self.sourceIcon.alpha = 0
            } completion: { [weak self] in self?.didReveal() }
        }
    }

    func dismiss(completion: @escaping () -> Void) {
        stopAnimation()
        glass.isUserInteractionEnabled = false
        if let keyboardHeight {
            animate(duration: 0.23, timing: UICubicTimingParameters(animationCurve: .easeIn)) {
                self.place(self.panelFrame.offsetBy(dx: 0, dy: keyboardHeight), radius: self.openedRadius)
            } completion: { [weak self] in self?.removeFromWindow(); completion() }
        } else {
            let origin = sourceFrame
            animate(duration: 0.44, timing: UISpringTimingParameters(dampingRatio: 0.72)) {
                self.place(origin, radius: min(origin.width, origin.height) / 2,
                           alpha: 0, scale: self.contentScale(fitting: origin))
                self.glass.effect = nil
                self.sourceIcon.frame = origin
                self.sourceIcon.alpha = 1
            } completion: { [weak self] in self?.removeFromWindow(); completion() }
        }
    }

    func removeFromWindow() {
        stopAnimation()
        guard viewIfLoaded?.superview != nil else { return }
        beginAppearanceTransition(false, animated: false)
        view.removeFromSuperview()
        endAppearanceTransition()
        host?.willMove(toParent: nil)
        host?.view.removeFromSuperview()
        host?.removeFromParent()
        host = nil
        if source?.window != nil { UIAccessibility.post(notification: .layoutChanged, argument: nil) }
    }

    private var sourceFrame: CGRect {
        guard let source, source.window === view.window else { return panelFrame }
        return view.convert(source.bounds, from: source)
    }

    private func contentScale(fitting frame: CGRect) -> CGFloat {
        min(1, min(frame.width / max(1, contentSize.width), frame.height / max(1, contentSize.height)))
    }

    private func place(_ frame: CGRect, radius: CGFloat, alpha: CGFloat = 1, scale: CGFloat = 1) {
        glass.frame = frame
        if #available(iOS 26.0, *) {
            glass.cornerConfiguration = .corners(radius: .fixed(Double(radius)))
        } else {
            glass.layer.cornerRadius = radius
            glass.layer.cornerCurve = .continuous
        }
        host?.view.bounds = CGRect(origin: .zero, size: contentSize)
        host?.view.center = CGPoint(x: frame.width / 2, y: frame.height / 2)
        host?.view.transform = CGAffineTransform(scaleX: scale, y: scale)
        host?.view.alpha = alpha
    }

    private func didReveal() {
        glass.isUserInteractionEnabled = true
        UIAccessibility.post(notification: .layoutChanged, argument: host?.view)
    }

    private func stopAnimation() {
        guard let current = animator else { return }
        animator = nil
        if current.state == .active {
            current.stopAnimation(false)
            current.finishAnimation(at: .current)
        }
    }

    private func animate(duration: TimeInterval, timing: UITimingCurveProvider,
                         changes: @escaping () -> Void, completion: @escaping () -> Void) {
        if UIAccessibility.isReduceMotionEnabled {
            UIView.performWithoutAnimation(changes)
            completion()
            return
        }
        let animation = UIViewPropertyAnimator(duration: duration, timingParameters: timing)
        animation.addAnimations(changes)
        animation.addCompletion { [weak self] position in
            guard position == .end else { return }
            self?.animator = nil
            completion()
        }
        animator = animation
        animation.startAnimation()
    }
}

private final class ComposerAttachmentOverlay: UIView {
    weak var source: UIView?
    weak var passthroughControl: UIControl?
    var onEscape: (() -> Void)?

    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        let target = super.hitTest(point, with: event)
        if let passthroughControl, target === passthroughControl, let source, source.window === window,
           convert(source.bounds, from: source).contains(point) {
            return nil
        }
        return target
    }

    override func accessibilityPerformEscape() -> Bool {
        onEscape?()
        return true
    }
}

private struct ComposerAttachmentRows: View {
    let maximum: CGSize
    let keyboardSheet: Bool
    let radius: CGFloat
    let onSelect: (ComposerAttachmentAction) -> Void

    @ScaledMetric(relativeTo: .body) private var iconDiameter: CGFloat = 44
    @ScaledMetric(relativeTo: .body) private var floatingRowHeight: CGFloat = 64

    private var iconCenter: CGFloat { max(radius, iconDiameter / 2 + 12) }
    private var rowHeight: CGFloat {
        keyboardSheet
            ? max(iconDiameter + 8, (maximum.height - 2 * iconCenter) / CGFloat(ComposerAttachmentAction.allCases.count - 1))
            : floatingRowHeight
    }

    var body: some View {
        ViewThatFits(in: .vertical) {
            rows
            ScrollView { rows }
        }
        .font(CodyTypography.bodyLarge)
        .foregroundStyle(CodyColors.textPrimary)
        .buttonStyle(.plain)
        .frame(width: maximum.width)
        .frame(height: keyboardSheet ? maximum.height : nil)
        .frame(maxHeight: maximum.height)
        .fixedSize(horizontal: false, vertical: !keyboardSheet)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("composer-action-menu")
    }

    private var rows: some View {
        VStack(spacing: 0) {
            ForEach(ComposerAttachmentAction.allCases, id: \.self) { action in
                Button { onSelect(action) } label: {
                    HStack(spacing: 12) {
                        CodyIconView(action.icon, size: 25)
                            .frame(width: iconDiameter, height: iconDiameter)
                            .background(Color(uiColor: .secondarySystemFill), in: Circle())
                            .accessibilityHidden(true)
                        Text(action.title)
                        Spacer(minLength: 0)
                        CodyIconView(.chevronRight, size: 14)
                            .accessibilityHidden(true)
                    }
                    .padding(.leading, iconCenter - iconDiameter / 2)
                    .padding(.trailing, 24)
                    .padding(.vertical, 4)
                    .frame(minHeight: rowHeight)
                    .contentShape(Rectangle())
                }
            }
        }
        .padding(.vertical, max(0, iconCenter - rowHeight / 2))
    }
}
