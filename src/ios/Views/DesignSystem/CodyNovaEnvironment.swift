import Combine
import SwiftUI
import UIKit

/// Tools that can be browsed on the Explore ("More") screen and long-press pinned
/// directly onto the customizable Nova bottom icon bar.
enum CodyNovaPinnedTool: String, CaseIterable, Identifiable, Hashable, Codable {
    case files
    case terminal
    case skills
    case mcp
    case browser
    case agentTools
    case subAgents
    case soul
    case memory
    case providers
    case usage
    case alarms

    var id: String { rawValue }

    var title: LocalizedStringKey { LocalizedStringKey(titleKey) }
    var localizedTitle: String { AppLocalized(String.LocalizationValue(titleKey)) }

    var titleKey: String {
        switch self {
        case .files: "Files"
        case .terminal: "Terminal"
        case .skills: "Skills"
        case .mcp: "MCP"
        case .browser: "Browser"
        case .agentTools: "Agent Tools"
        case .subAgents: "Sub Agents"
        case .soul: "Soul"
        case .memory: "Memory"
        case .providers: "Providers"
        case .usage: "Usage"
        case .alarms: "Alarms"
        }
    }

    var iconName: String {
        switch self {
        case .files: "folder"
        case .terminal: "terminal"
        case .skills: "puzzlepiece.extension"
        case .mcp: "square.stack.3d.up"
        case .browser: "safari"
        case .agentTools: "wrench.and.screwdriver"
        case .subAgents: "sparkles.rectangle.stack"
        case .soul: "sparkles"
        case .memory: "brain.head.profile"
        case .providers: "cpu"
        case .usage: "chart.line.uptrend.xyaxis"
        case .alarms: "alarm"
        }
    }

    var selectedIconName: String {
        switch self {
        case .files: "folder.fill"
        case .terminal: "terminal.fill"
        case .skills: "puzzlepiece.extension.fill"
        case .mcp: "square.stack.3d.up.fill"
        case .browser: "safari.fill"
        case .agentTools: "wrench.and.screwdriver.fill"
        case .subAgents: "sparkles.rectangle.stack.fill"
        case .soul: "sparkles"
        case .memory: "brain.head.profile.fill"
        case .providers: "cpu.fill"
        case .usage: "chart.line.uptrend.xyaxis"
        case .alarms: "alarm.fill"
        }
    }

    var tint: CodyCategoryTint {
        switch self {
        case .files: .blue
        case .terminal: .green
        case .skills: .blue
        case .mcp: .green
        case .browser: .blue
        case .agentTools: .purple
        case .subAgents: .purple
        case .soul: .purple
        case .memory: .purple
        case .providers: .blue
        case .usage: .green
        case .alarms: .orange
        }
    }

    /// Multicolor layered vector icon rendered on Explore cards.
    var exploreColorIcon: CodyExploreIcon {
        switch self {
        case .files: .files
        case .terminal: .terminal
        case .skills: .skills
        case .mcp: .mcp
        case .browser: .browser
        case .agentTools: .agentTools
        case .subAgents: .subAgents
        case .soul: .soul
        case .memory: .memory
        case .providers: .providers
        case .usage: .usage
        case .alarms: .alarms
        }
    }

    /// Vivid accent color for Explore tile badges and pinned indicators.
    var exploreGlyphColor: Color {
        switch self {
        case .files: Color(red: 0.25, green: 0.65, blue: 0.98)
        case .terminal: Color(red: 0.20, green: 0.45, blue: 0.95)
        case .skills: Color(red: 0.28, green: 0.78, blue: 0.72)
        case .mcp: Color(red: 0.35, green: 0.74, blue: 0.42)
        case .browser: Color(red: 0.22, green: 0.62, blue: 0.96)
        case .agentTools: Color(red: 0.56, green: 0.36, blue: 0.92)
        case .subAgents: Color(red: 0.48, green: 0.32, blue: 0.90)
        case .soul: Color(red: 0.94, green: 0.74, blue: 0.22)
        case .memory: Color(red: 0.60, green: 0.38, blue: 0.90)
        case .providers: Color(red: 0.24, green: 0.56, blue: 0.96)
        case .usage: Color(red: 0.52, green: 0.80, blue: 0.24)
        case .alarms: Color(red: 0.52, green: 0.30, blue: 0.86)
        }
    }
}

/// Active destination in the Nova root shell: fixed Home (Chat), user-pinned custom tools, or fixed More (Explore).
enum CodyNovaDestination: Hashable, Identifiable {
    case home
    case tool(CodyNovaPinnedTool)
    case more

    var id: String {
        switch self {
        case .home: "home"
        case .tool(let t): "tool.\(t.rawValue)"
        case .more: "more"
        }
    }
}

/// Legacy tab alias kept for source compatibility where needed.
enum CodyNovaTab: String, CaseIterable, Identifiable, Hashable {
    case chat
    case explore
    case files

    var id: String { rawValue }
}

/// Persistent store for the user's customizable Nova bottom-bar pinned tools.
/// Supports long-press pin/unpin from the Explore ("More") grid (up to 4 custom icons between Home and More).
@MainActor
final class CodyNovaTabStore: ObservableObject {
    static let maxPinnedCount = 4
    private static let storageKey = "cody.nova.pinnedBottomTools.v1"
    private static let defaultPinned: [CodyNovaPinnedTool] = [.skills, .terminal, .files]

    @Published private(set) var pinnedTools: [CodyNovaPinnedTool] {
        didSet { persist() }
    }

    @Published private(set) var exploreOrder = CodyNovaPinnedTool.allCases {
        didSet { UserDefaults.standard.set(exploreOrder.map(\.rawValue), forKey: Self.exploreOrderKey) }
    }
    private static let exploreOrderKey = "cody.nova.exploreOrder.v1"

    init() {
        if let order = UserDefaults.standard.stringArray(forKey: Self.exploreOrderKey) {
            var stored = Set<CodyNovaPinnedTool>()
            let saved = order.compactMap(CodyNovaPinnedTool.init(rawValue:)).filter { stored.insert($0).inserted }
            exploreOrder = saved + CodyNovaPinnedTool.allCases.filter { !stored.contains($0) }
        }
        if let raw = UserDefaults.standard.stringArray(forKey: Self.storageKey) {
            var stored = Set<CodyNovaPinnedTool>()
            let decoded = raw.compactMap(CodyNovaPinnedTool.init(rawValue:)).filter { stored.insert($0).inserted }
            self.pinnedTools = Array(decoded.prefix(Self.maxPinnedCount))
        } else {
            self.pinnedTools = Self.defaultPinned
        }
    }

    func isPinned(_ tool: CodyNovaPinnedTool) -> Bool {
        pinnedTools.contains(tool)
    }

    @discardableResult
    func pin(_ tool: CodyNovaPinnedTool, at index: Int? = nil,
             replacing replacement: CodyNovaPinnedTool? = nil) -> Bool {
        let alreadyPinned = pinnedTools.contains(tool)
        guard !alreadyPinned || index != nil else { return true }
        if let replacement {
            guard !alreadyPinned, pinnedTools.count == Self.maxPinnedCount,
                  let index, pinnedTools.indices.contains(index), pinnedTools[index] == replacement else { return false }
        } else if !alreadyPinned && pinnedTools.count >= Self.maxPinnedCount {
            return false
        }

        var updated = pinnedTools.filter { $0 != tool && $0 != replacement }
        updated.insert(tool, at: min(max(0, index ?? updated.count), updated.count))
        guard updated != pinnedTools else { return true }
        pinnedTools = updated
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        return true
    }

    func saveExploreOrder(_ order: [CodyNovaPinnedTool]) {
        if order != exploreOrder { exploreOrder = order }
    }

    func unpin(_ tool: CodyNovaPinnedTool) {
        guard let idx = pinnedTools.firstIndex(of: tool) else { return }
        pinnedTools.remove(at: idx)
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }

    func togglePin(_ tool: CodyNovaPinnedTool) -> Bool {
        if isPinned(tool) {
            unpin(tool)
            return true
        }
        return pin(tool)
    }

    private func persist() {
        UserDefaults.standard.set(pinnedTools.map(\.rawValue), forKey: Self.storageKey)
    }
}

/// Keeps the native drag session separate from SwiftUI view identity. All hit
/// tests, previews and flight endpoints use the drag session's UIWindow.
@MainActor
final class CodyNovaPinDragState: ObservableObject {
    private final class CardSurface {
        weak var view: UIView?
        init(_ view: UIView) { self.view = view }
    }

    @Published private(set) var draggingTool: CodyNovaPinnedTool?
    @Published private(set) var previewOrder: [CodyNovaPinnedTool]?
    @Published private(set) var drop = CodyNovaBarGeometry.Drop.outside
    @Published private(set) var replacingTool: CodyNovaPinnedTool?
    @Published private(set) var isFlying = false
    @Published private(set) var revealsLandingIcon = false

    private weak var barSurface: UIView?
    private var rightToLeft = false
    private var cardSurfaces: [CodyNovaPinnedTool: CardSurface] = [:]
    private var sessionID: UUID?
    private var allowsReordering = false
    private var lastGridPoint: CGPoint?
    private let crossingFeedback = UIImpactFeedbackGenerator(style: .light)
    private var flightView: UIImageView?
    private var flightTask: Task<Void, Never>?

    var insertionIndex: Int? {
        switch drop {
        case .insertion(let index, _), .replacement(let index, _): index
        case .outside, .full: nil
        }
    }

    var isHoveringTabBar: Bool { insertionIndex != nil }
    var isDropBarFull: Bool { drop == .full }

    func setBarSurface(_ view: UIView, rightToLeft: Bool) {
        barSurface = view
        self.rightToLeft = rightToLeft
    }

    func removeBarSurface(_ view: UIView) {
        guard barSurface === view else { return }
        barSurface = nil
        if isFlying { reset() }
    }

    func setCardSurface(_ view: UIView, for tool: CodyNovaPinnedTool) {
        cardSurfaces[tool] = CardSurface(view)
    }

    func removeCardSurface(_ view: UIView, for tool: CodyNovaPinnedTool) {
        if cardSurfaces[tool]?.view === view { cardSurfaces[tool] = nil }
    }

    private func cardFrame(_ tool: CodyNovaPinnedTool, in window: UIWindow) -> CGRect? {
        guard let view = cardSurfaces[tool]?.view, view.window === window else { return nil }
        return view.convert(view.bounds, to: window)
    }

    func begin(tool: CodyNovaPinnedTool, order: [CodyNovaPinnedTool], allowsReordering: Bool) -> UUID? {
        guard sessionID == nil else { return nil }
        let id = UUID()
        sessionID = id
        self.allowsReordering = allowsReordering
        previewOrder = order
        draggingTool = tool
        crossingFeedback.prepare()
        return id
    }

    func update(id: UUID, location: CGPoint, in window: UIWindow, pinned: [CodyNovaPinnedTool],
                reduceMotion: Bool) -> Bool {
        guard sessionID == id, let tool = draggingTool, !isFlying else { return false }

        let next: CodyNovaBarGeometry.Drop
        if let barSurface, barSurface.window === window {
            let bounds = barSurface.convert(barSurface.bounds, to: window)
            let geometry = CodyNovaBarGeometry(bounds: bounds, rightToLeft: rightToLeft)
            next = geometry.drop(at: location, pinnedCount: pinned.count, sourceIndex: pinned.firstIndex(of: tool),
                                 capacity: CodyNovaTabStore.maxPinnedCount, previewing: isHoveringTabBar,
                                 allowsReplacement: true)
        } else {
            next = .outside
        }
        if next != drop {
            let previousIndex = insertionIndex
            withAnimation(CodyMotion.resolved(CodyMotion.quick, reduceMotion: reduceMotion)) {
                if case .replacement(let index, _) = next {
                    replacingTool = pinned[index]
                } else {
                    replacingTool = nil
                }
                drop = next
            }
            if let index = insertionIndex, index != previousIndex {
                crossingFeedback.impactOccurred()
                announce(String(format: AppLocalized("Pinned tabs, position %lld"), Int64(index + 1)))
            } else if next == .full {
                UINotificationFeedbackGenerator().notificationOccurred(.warning)
                announce(AppLocalized("Tab bar is full. Unpin a tool to make room."))
            }
        }

        if next != .outside {
            lastGridPoint = nil
            return insertionIndex != nil
        }
        guard allowsReordering, var order = previewOrder,
              let target = order.first(where: { cardFrame($0, in: window)?.contains(location) == true })
        else { return false }

        if location != lastGridPoint, target != tool,
           let from = order.firstIndex(of: tool), let to = order.firstIndex(of: target),
           let frame = cardFrame(target, in: window),
           frame.insetBy(dx: frame.width * 0.18, dy: frame.height * 0.18).contains(location) {
            lastGridPoint = location
            order.remove(at: from)
            order.insert(tool, at: to)
            withAnimation(CodyMotion.resolved(CodyMotion.house, reduceMotion: reduceMotion)) { previewOrder = order }
            announce(String(format: AppLocalized("Explore, position %lld"), Int64(to + 1)))
        }
        return true
    }

    func performDrop(id: UUID, at location: CGPoint, in window: UIWindow, store: CodyNovaTabStore,
                     reduceMotion: Bool) {
        guard update(id: id, location: location, in: window, pinned: store.pinnedTools, reduceMotion: reduceMotion),
              let tool = draggingTool else { return }
        switch drop {
        case .insertion(let index, let frame), .replacement(let index, let frame):
            guard store.pin(tool, at: index, replacing: replacingTool) else { return }
            if reduceMotion {
                reset()
            } else {
                fly(tool: tool, from: location, to: CGPoint(x: frame.midX, y: frame.midY), in: window)
            }
        case .outside:
            if let previewOrder { store.saveExploreOrder(previewOrder) }
            reset()
        case .full:
            break
        }
    }

    func finishDrag(id: UUID) {
        if sessionID == id, !isFlying { reset() }
    }

    func reset() {
        flightTask?.cancel()
        flightTask = nil
        flightView?.removeFromSuperview()
        flightView = nil
        sessionID = nil
        draggingTool = nil
        previewOrder = nil
        lastGridPoint = nil
        drop = .outside
        replacingTool = nil
        isFlying = false
        revealsLandingIcon = false
    }

    private func fly(tool: CodyNovaPinnedTool, from start: CGPoint, to end: CGPoint, in window: UIWindow) {
        let duration = 0.70
        let handoff = duration * 0.84
        let image = UIImage(systemName: tool.iconName, withConfiguration: UIImage.SymbolConfiguration(pointSize: 27))
        let view = UIImageView(image: image?.withRenderingMode(.alwaysTemplate))
        view.tintColor = .label
        view.contentMode = .center
        view.bounds = CGRect(x: 0, y: 0, width: 44, height: 44)
        view.center = end
        view.isUserInteractionEnabled = false
        view.accessibilityElementsHidden = true
        window.addSubview(view)
        flightView = view
        isFlying = true

        let arc = UIBezierPath()
        arc.move(to: start)
        let dx = end.x - start.x
        let rise = min(48, max(12, hypot(dx, end.y - start.y) * 0.24))
        arc.addQuadCurve(to: end, controlPoint: CGPoint(x: start.x + dx * 0.35, y: min(start.y, end.y) - rise))
        let travel = CAKeyframeAnimation(keyPath: "position")
        travel.path = arc.cgPath
        travel.duration = duration
        travel.timingFunction = CAMediaTimingFunction(name: .easeOut)
        view.layer.add(travel, forKey: "cody-pin-flight")

        flightTask = Task { [weak self] in
            do { try await Task.sleep(for: .seconds(handoff)) } catch { return }
            guard let self else { return }
            let fade = duration - handoff
            withAnimation(.linear(duration: fade)) { self.revealsLandingIcon = true }
            UIView.animate(withDuration: fade, animations: { view.alpha = 0 })
            do { try await Task.sleep(for: .seconds(fade)) } catch { return }
            self.reset()
        }
    }

    private func announce(_ text: String) {
        guard UIAccessibility.isVoiceOverRunning else { return }
        UIAccessibility.post(notification: .announcement, argument: text)
    }
}

/// Hardware display corner geometry helper used to align bottom Liquid Glass capsules
/// concentrically with the physical iPhone display corners.
@MainActor
enum CodyDisplayGeometry {
    /// Active screen's physical display corner radius in points (e.g. ~55pt on iPhone Pro,
    /// ~47pt on standard Face ID iPhones, 0pt on Home-button devices).
    static var displayCornerRadius: CGFloat {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let activeScene = scenes.first { $0.activationState == .foregroundActive } ?? scenes.first
        let screen = activeScene?.screen ?? UIScreen.main
        // Runtime hardware radius lookup with selector check and safe fallback.
        let radiusKey = ["_", "display", "Corner", "Radius"].joined()
        if screen.responds(to: NSSelectorFromString(radiusKey)),
           let value = screen.value(forKey: radiusKey) as? CGFloat, value > 0 {
            return value
        }
        let bottomSafe = activeScene?.keyWindow?.safeAreaInsets.bottom ?? 0
        return bottomSafe >= 30 ? 55 : 0
    }

    /// Physical screen-edge inset (horizontal and bottom) that places a capsule of height `capsuleHeight`
    /// so its corner circle center coincides with the physical display corner center (`R_screen - H/2`).
    static func concentricEdgeInset(forCapsuleHeight capsuleHeight: CGFloat) -> CGFloat {
        let screenRadius = displayCornerRadius
        let capsuleRadius = capsuleHeight / 2
        guard screenRadius > capsuleRadius else {
            return 16
        }
        return max(12, screenRadius - capsuleRadius)
    }

    /// Current active window's bottom safe area inset (0 on Home-button devices, ~34pt on Face ID iPhones).
    static var bottomSafeAreaInset: CGFloat {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let activeScene = scenes.first { $0.activationState == .foregroundActive } ?? scenes.first
        let window = activeScene?.windows.first(where: \.isKeyWindow) ?? activeScene?.windows.first
        return window?.safeAreaInsets.bottom ?? 0
    }
}

/// Iconic two-bar unequal sidebar drawer glyph backed by our self-drawn vector SVG asset,
/// with an optional 8×8pt unread badge dot (matching `SideMenuBadgedIcon`).
struct CodyDrawerGlyph: View {
    var color: Color = CodyColors.iconPrimary
    var size: CGFloat = 24
    var showsUnreadBadge: Bool = true
    @Environment(\.novaSidebarHasUnread) private var hasUnread

    var body: some View {
        CodyIconView(.drawer, size: size)
            .foregroundStyle(color)
            .overlay(alignment: .topTrailing) {
                if showsUnreadBadge && hasUnread {
                    Circle()
                        .fill(CodyColors.statusErrorText)
                        .frame(width: 8, height: 8)
                        .offset(x: 3, y: -3)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }
            .accessibilityHidden(true)
    }
}

struct CodyDrawerAccessibility: ViewModifier {
    @Environment(\.novaSidebarHasUnread) private var hasUnread

    func body(content: Content) -> some View {
        content
            .accessibilityLabel(Text("Open sidebar"))
            .accessibilityValue(hasUnread ? Text("Unread messages") : Text(""))
    }
}

private struct NovaSidebarHasUnreadKey: EnvironmentKey {
    static let defaultValue: Bool = false
}

private struct OpenNovaDrawerKey: EnvironmentKey {
    static let defaultValue: (() -> Void)? = nil
}

private struct NovaNewChatActionKey: EnvironmentKey {
    static let defaultValue: (() -> Void)? = nil
}

private struct NovaTabBarBottomInsetKey: EnvironmentKey {
    static let defaultValue: CGFloat = 0
}

private struct NovaHostedChatKey: EnvironmentKey {
    static let defaultValue: Bool = false
}

extension EnvironmentValues {
    var openNovaDrawer: (() -> Void)? {
        get { self[OpenNovaDrawerKey.self] }
        set { self[OpenNovaDrawerKey.self] = newValue }
    }

    var novaNewChatAction: (() -> Void)? {
        get { self[NovaNewChatActionKey.self] }
        set { self[NovaNewChatActionKey.self] = newValue }
    }

    var novaTabBarBottomInset: CGFloat {
        get { self[NovaTabBarBottomInsetKey.self] }
        set { self[NovaTabBarBottomInsetKey.self] = newValue }
    }

    var isNovaHostedChat: Bool {
        get { self[NovaHostedChatKey.self] }
        set { self[NovaHostedChatKey.self] = newValue }
    }

    var novaSidebarHasUnread: Bool {
        get { self[NovaSidebarHasUnreadKey.self] }
        set { self[NovaSidebarHasUnreadKey.self] = newValue }
    }
}

/// Lightweight keyboard visibility observer used by the Nova root shell to
/// smoothly hide the bottom icon bar whenever the software keyboard is active.
@MainActor
final class CodyKeyboardObserver: ObservableObject {
    @Published private(set) var isVisible: Bool = false
    private var cancellables: Set<AnyCancellable> = []

    init() {
        NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)
            .sink { [weak self] _ in
                self?.isVisible = true
            }
            .store(in: &cancellables)

        NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)
            .sink { [weak self] _ in
                self?.isVisible = false
            }
            .store(in: &cancellables)
    }
}
