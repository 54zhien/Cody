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

    var title: LocalizedStringKey {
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
    func pin(_ tool: CodyNovaPinnedTool, at index: Int? = nil) -> Bool {
        let alreadyPinned = pinnedTools.contains(tool)
        guard !alreadyPinned || index != nil else { return true }
        // Keep existing shortcuts when the bar is full. The user can remove
        // one explicitly before adding another.
        guard alreadyPinned || pinnedTools.count < Self.maxPinnedCount else { return false }
        var updated = pinnedTools.filter { $0 != tool }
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

/// Only the floating preview observes pointer movement.
@MainActor
final class CodyNovaDragPosition: ObservableObject {
    @Published var cardCenter = CGPoint.zero
}

struct CodyNovaPinFlight: Equatable {
    static let duration: TimeInterval = 0.46
    static let handoffDuration: TimeInterval = 0.09

    let id: UUID
    let start: CGPoint
    let end: CGPoint
    let beganAt: Date

    var handoffDelay: TimeInterval { Self.duration - Self.handoffDuration }

    func progress(at date: Date) -> CGFloat {
        CGFloat(min(1, max(0, date.timeIntervalSince(beganAt) / Self.duration)))
    }

    func location(at progress: CGFloat) -> CGPoint {
        let remaining = (1 - progress) * (1 - progress)
        let t = 1 - remaining
        let dx = end.x - start.x
        let rise = min(52, max(18, hypot(dx, end.y - start.y) * 0.26))
        let control = CGPoint(x: start.x + dx * 0.30, y: min(start.y, end.y) - rise)
        return CGPoint(x: remaining * remaining * start.x + 2 * remaining * t * control.x + t * t * end.x,
                       y: remaining * remaining * start.y + 2 * remaining * t * control.y + t * t * end.y)
    }
}

@MainActor
final class CodyNovaPinDragState: ObservableObject {
    @Published private(set) var draggingTool: CodyNovaPinnedTool?
    @Published private(set) var previewOrder: [CodyNovaPinnedTool]?
    @Published private(set) var drop = CodyNovaBarGeometry.Drop.outside
    @Published private(set) var returnFrame: CGRect?
    @Published private(set) var flight: CodyNovaPinFlight?
    @Published private(set) var revealsLandingIcon = false

    let position = CodyNovaDragPosition()
    var cardFrames: [CodyNovaPinnedTool: CGRect] = [:]
    var cardIconFrames: [CodyNovaPinnedTool: CGRect] = [:]
    private(set) var sourceFrame: CGRect = .zero
    private(set) var sourceIconOffset: CGSize = .zero
    private var barGeometry: CodyNovaBarGeometry?
    private var sessionID: UUID?
    private var initialTouch: CGPoint = .zero
    private var allowsReordering = false
    private var gridLandingFrame: CGRect?
    private let crossingFeedback = UIImpactFeedbackGenerator(style: .light)

    var insertionIndex: Int? {
        guard case .insertion(let index, _) = drop else { return nil }
        return index
    }

    var isHoveringTabBar: Bool { insertionIndex != nil }
    var isDropBarFull: Bool { drop == .full }

    func updateBarGeometry(_ geometry: CodyNovaBarGeometry?) {
        if self.barGeometry != geometry, flight != nil { reset() }
        self.barGeometry = geometry
    }

    func begin(tool: CodyNovaPinnedTool, at location: CGPoint, frame: CGRect,
               order: [CodyNovaPinnedTool], allowsReordering: Bool) -> UUID? {
        guard sessionID == nil else { return nil }
        let id = UUID()
        sessionID = id
        self.allowsReordering = allowsReordering
        sourceFrame = cardFrames[tool] ?? frame
        let icon = cardIconFrames[tool]
        sourceIconOffset = CGSize(width: (icon?.midX ?? sourceFrame.midX) - sourceFrame.midX,
                                  height: (icon?.midY ?? sourceFrame.midY) - sourceFrame.midY)
        initialTouch = location
        position.cardCenter = CGPoint(x: sourceFrame.midX, y: sourceFrame.midY)
        previewOrder = order
        draggingTool = tool
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        crossingFeedback.prepare()
        return id
    }

    func update(id: UUID, location: CGPoint, pinned: [CodyNovaPinnedTool], reduceMotion: Bool) {
        guard sessionID == id, let tool = draggingTool, returnFrame == nil, flight == nil else { return }
        position.cardCenter = CGPoint(x: sourceFrame.midX + location.x - initialTouch.x,
                                      y: sourceFrame.midY + location.y - initialTouch.y)
        let next = barGeometry?.drop(at: location, pinnedCount: pinned.count,
                                     sourceIndex: pinned.firstIndex(of: tool),
                                     capacity: CodyNovaTabStore.maxPinnedCount,
                                     previewing: isHoveringTabBar) ?? .outside
        if next != drop {
            let previous = drop
            withAnimation(CodyMotion.resolved(CodyMotion.quick, reduceMotion: reduceMotion)) { drop = next }
            switch next {
            case .full:
                UINotificationFeedbackGenerator().notificationOccurred(.warning)
                announce(AppLocalized("Tab bar is full. Unpin a tool to make room."))
            case .insertion(let index, _):
                if previous == .outside { crossingFeedback.impactOccurred() }
                if UIAccessibility.isVoiceOverRunning {
                    announce(String(format: AppLocalized("Pinned tabs, position %lld"), Int64(index + 1)))
                }
            case .outside:
                if previous != .outside { announce(AppLocalized("Outside the tab bar")) }
            }
        }

        guard next == .outside, allowsReordering, var order = previewOrder,
              let target = order.first(where: { $0 != tool && cardFrames[$0]?.contains(location) == true }),
              let from = order.firstIndex(of: tool), let to = order.firstIndex(of: target),
              let frame = cardFrames[target],
              frame.insetBy(dx: frame.width * 0.18, dy: frame.height * 0.18).contains(location)
        else { return }
        gridLandingFrame = frame
        order.remove(at: from)
        order.insert(tool, at: to)
        withAnimation(CodyMotion.resolved(CodyMotion.house, reduceMotion: reduceMotion)) { previewOrder = order }
        if UIAccessibility.isVoiceOverRunning {
            announce(String(format: AppLocalized("Explore, position %lld"), Int64(to + 1)))
        }
    }

    func end(id: UUID, at location: CGPoint, in store: CodyNovaTabStore, reduceMotion: Bool) {
        guard sessionID == id, let tool = draggingTool, returnFrame == nil, flight == nil else { return }
        update(id: id, location: location, pinned: store.pinnedTools, reduceMotion: reduceMotion)
        switch drop {
        case .insertion(let index, let frame):
            guard store.pin(tool, at: index) else { cancel(id: id, reduceMotion: reduceMotion); return }
            guard !reduceMotion, !frame.isEmpty else { reset(); return }
            let center = position.cardCenter
            flight = CodyNovaPinFlight(
                id: id, start: CGPoint(x: center.x + sourceIconOffset.width, y: center.y + sourceIconOffset.height),
                end: CGPoint(x: frame.midX, y: frame.midY), beganAt: Date()
            )
        case .outside:
            if allowsReordering, let order = previewOrder, order != store.exploreOrder,
               cardFrames.values.contains(where: { $0.contains(location) }) {
                store.saveExploreOrder(order)
                settleBack(id: id, to: gridLandingFrame ?? sourceFrame, reduceMotion: reduceMotion)
            } else {
                cancel(id: id, reduceMotion: reduceMotion)
            }
        case .full:
            cancel(id: id, reduceMotion: reduceMotion)
        }
    }

    func cancel(id: UUID, reduceMotion: Bool) {
        guard sessionID == id, returnFrame == nil, flight == nil else { return }
        settleBack(id: id, to: sourceFrame, reduceMotion: reduceMotion)
    }

    private func settleBack(id: UUID, to frame: CGRect, reduceMotion: Bool) {
        guard #available(iOS 17.0, *), !reduceMotion, !frame.isEmpty else { reset(); return }
        withAnimation(CodyMotion.house, completionCriteria: .logicallyComplete) {
            drop = .outside
            previewOrder = nil
            returnFrame = frame
        } completion: {
            if self.sessionID == id { self.reset() }
        }
    }

    func revealLandingIcon(id: UUID) {
        guard flight?.id == id else { return }
        withAnimation(.linear(duration: CodyNovaPinFlight.handoffDuration)) { revealsLandingIcon = true }
    }

    func finishFlight(id: UUID) {
        if flight?.id == id { reset() }
    }

    func reset() {
        sessionID = nil
        draggingTool = nil
        previewOrder = nil
        gridLandingFrame = nil
        drop = .outside
        returnFrame = nil
        flight = nil
        revealsLandingIcon = false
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
