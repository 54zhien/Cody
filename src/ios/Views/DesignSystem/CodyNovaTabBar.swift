import SwiftUI
import UIKit

/// Compact customizable icon-only bottom bar (`Home` · pinned custom tools · `More`).
///
/// Design rules:
/// - Centered compact layout: slots use a capped max width so removing tools pulls the remaining
///   icons inward toward the center instead of stretching them across the screen edges.
/// - The dock has one calm solid surface. Selection is a tinted shape inside it.
/// - During a horizontal scrub the selection indicator becomes a Liquid Glass ball.
/// - Horizontal scrubbing moves the ball and commits selection on release.
/// - Long-pressing a pinned custom tool lifts its slot for the unpin action.
/// - While dragging an Explore card over the bar, smoothly inserts a live preview icon slot so the
///   centered bar expands outward to welcome the dropped tool.
struct CodyNovaTabBar: View {
    @Binding var selection: CodyNovaDestination
    @ObservedObject var tabStore: CodyNovaTabStore
    @ObservedObject var pinDragState: CodyNovaPinDragState
    @ObservedObject private var jobs = AgentJobRegistry.shared
    var onSelectDestination: ((CodyNovaDestination) -> Void)? = nil
    var onReselect: ((CodyNovaDestination) -> Void)? = nil

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.layoutDirection) private var layoutDirection
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    private struct PinLift {
        var tool: CodyNovaPinnedTool
        var translation: CGSize
        var insertionIndex: Int?
    }

    @GestureState private var pinLift: PinLift?
    @GestureState private var scrubTracking = false
    @State private var unpinMenuTool: CodyNovaPinnedTool?
    @State private var isScrubbing = false
    @State private var suppressesTabTap = false
    @State private var scrubX: CGFloat = 0
    @State private var scrubHoveredDestination: CodyNovaDestination?
    @State private var scrubFeedback = UISelectionFeedbackGenerator()

    static let barHeight: CGFloat = 58
    static let bottomPadding: CGFloat = 0
    /// Total height reserved above the system bottom safe area so the Composer never overlaps the bar.
    static let totalClearance: CGFloat = barHeight + bottomPadding

    private static let restingPillMinWidth: CGFloat = 54
    private static let restingPillWidth: CGFloat = 68
    private static let restingPillHeight: CGFloat = 46
    private static let scrubbingBallSize: CGFloat = 46

    private var subAgentActivity: SubAgentActivity? {
        jobs.subAgentActivities.values.max { $0.rawValue < $1.rawValue }
    }

    private var allDestinations: [CodyNovaDestination] {
        var items: [CodyNovaDestination] = [.home]
        items.append(contentsOf: tabStore.pinnedTools.map { .tool($0) })
        items.append(.more)
        return items
    }

    var body: some View {
        let destinations = allDestinations
        let dropSlot = pinDragState.insertionIndex.flatMap { _ in pinDragState.draggingTool.map { CodyNovaDestination.tool($0) } }
        let items = displayedDestinations(dropSlot: dropSlot)
        let rightToLeft = layoutDirection == .rightToLeft

        GeometryReader { proxy in
            let geometry = CodyNovaBarGeometry(bounds: CGRect(origin: .zero, size: proxy.size),
                                              rightToLeft: rightToLeft)
            let globalGeometry = CodyNovaBarGeometry(bounds: proxy.frame(in: .global), rightToLeft: rightToLeft)
            let row = geometry.row(count: items.count)
            HStack(spacing: CodyNovaBarGeometry.spacing) {
                ForEach(Array(items.enumerated()), id: \.element) { index, destination in
                    tabSlot(for: destination, width: geometry.slotWidth(count: items.count),
                            isDropSlot: destination == dropSlot, geometry: globalGeometry, index: index)
                }
            }
            .frame(height: Self.barHeight)
            .background {
                if isScrubbing {
                    scrubbingDroplet
                        .position(x: scrubX - row.minX, y: Self.barHeight / 2)
                        .allowsHitTesting(false)
                        .transition(.scale(scale: 0.92).combined(with: .opacity))
                }
            }
            .modifier(CodyNovaBarSurface())
            .contentShape(Capsule())
            .simultaneousGesture(scrubGesture(items: destinations, geometry: geometry))
            .position(x: row.midX, y: row.midY)
        }
        .coordinateSpace(name: "novaTabBarSpace")
        .frame(height: Self.barHeight)
        .background {
            NovaToolBarMarker(state: pinDragState, rightToLeft: rightToLeft)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .allowsHitTesting(false)
        }
        .padding(.horizontal, 8)
        .padding(.bottom, Self.bottomPadding)
        .onChange(of: scrubTracking) { tracking in
            if !tracking, isScrubbing {
                // A cancelled recognizer resets GestureState without calling onEnded.
                Task { @MainActor in
                    await Task.yield()
                    if !scrubTracking { finishScrub(select: nil) }
                }
            }
        }
        .onChange(of: pinDragState.draggingTool) { tool in
            if tool != nil {
                unpinMenuTool = nil
                if isScrubbing { finishScrub(select: nil) }
            }
        }
        .onDisappear {
            isScrubbing = false
            suppressesTabTap = false
            scrubHoveredDestination = nil
            unpinMenuTool = nil
        }
        .animation(CodyMotion.resolved(CodyMotion.house, reduceMotion: reduceMotion), value: tabStore.pinnedTools)
        .animation(CodyMotion.resolved(CodyMotion.quick, reduceMotion: reduceMotion), value: isScrubbing)
    }

    private func displayedDestinations(dropSlot: CodyNovaDestination?) -> [CodyNovaDestination] {
        let moving = dropSlot ?? pinLift.map { .tool($0.tool) }
        let index = pinDragState.insertionIndex ?? pinLift?.insertionIndex
        guard let moving, let index else { return allDestinations }
        let replaced = pinDragState.replacingTool.map { CodyNovaDestination.tool($0) }
        var items = allDestinations.filter { $0 != moving && $0 != replaced }
        items.insert(moving, at: min(index + 1, items.count - 1))
        return items
    }

    @ViewBuilder
    private func tabSlot(for dest: CodyNovaDestination, width: CGFloat,
                         isDropSlot: Bool, geometry: CodyNovaBarGeometry, index: Int) -> some View {
        let isSelected = (selection == dest)
        let isVisuallyActive = isScrubbing ? (scrubHoveredDestination == dest) : isSelected
        let activity = dest == .tool(.subAgents) ? subAgentActivity : nil
        let showsActivity = activity != nil && !isScrubbing

        let capsuleLabel = ZStack {
            if isDropSlot {
                Capsule()
                    .fill(colorScheme == .dark ? Color.white.opacity(0.10) : Color.black.opacity(0.06))
                    .opacity(pinDragState.revealsLandingIcon ? 0 : 1)
            }
            if case .tool(let tool) = dest, pinLift?.tool == tool, !isSelected {
                restingMaterialPill
            }
            if isSelected && !isScrubbing {
                restingMaterialPill
                    .scaleEffect(x: showsActivity ? 1.04 : 1, y: showsActivity ? 1.08 : 1)
            }

            tabIcon(for: dest, selected: isVisuallyActive)
                .foregroundStyle(isVisuallyActive ? CodyColors.iconPrimary : CodyColors.iconSecondary)
                .modifier(CodyTabActivityMark(activity: isScrubbing ? nil : activity))
                .opacity(isDropSlot && !pinDragState.revealsLandingIcon ? 0 : 1)
        }
        .frame(width: min(width, Self.restingPillWidth))
        .frame(height: Self.restingPillHeight)
        .background {
            if dest == .tool(.subAgents) {
                Capsule()
                    .fill(CodyColors.interactiveSecondaryBg)
                    .frame(width: showsActivity ? 60 : 42, height: showsActivity ? 38 : 30)
                    .opacity(showsActivity && !isSelected ? 1 : 0)
            }
        }
        .animation(CodyMotion.resolved(CodyMotion.house, reduceMotion: reduceMotion), value: activity)
        .contentShape(Capsule())

        let button = Button {
            guard !isScrubbing, !suppressesTabTap, pinLift == nil, unpinMenuTool == nil,
                  pinDragState.draggingTool == nil else { return }
            if isSelected {
                onReselect?(dest)
            } else {
                UISelectionFeedbackGenerator().selectionChanged()
                select(dest)
            }
        } label: {
            capsuleLabel
        }
        .buttonStyle(CodyPressableButtonStyle())
        .accessibilityLabel(accessibilityLabel(for: dest))
        .accessibilityValue(Text(activity?.title ?? ""))
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])

        Group {
            if case .tool(let tool) = dest {
                button
                    .scaleEffect(pinLift?.tool == tool && !reduceMotion ? 1.12 : 1)
                    .offset(y: pinLift?.tool == tool && !reduceMotion
                            ? min(38, max(0, pinLift?.translation.height ?? 0)) : 0)
                    .modifier(PinnedTabEditingMotion(
                        isEditing: pinDragState.draggingTool != nil && !pinDragState.isFlying && !isDropSlot && !reduceMotion,
                        reversed: index.isMultiple(of: 2)
                    ))
                    .simultaneousGesture(pinnedToolGesture(for: tool, geometry: geometry))
                    .accessibilityAction(named: Text("Unpin from Tab Bar")) { unpin(tool) }
                    .popover(isPresented: Binding(
                        get: { unpinMenuTool == tool },
                        set: { if !$0, unpinMenuTool == tool { unpinMenuTool = nil } }
                    )) {
                        if #available(iOS 16.4, *) {
                            unpinMenuButton(for: tool).presentationCompactAdaptation(.popover)
                        } else {
                            unpinMenuButton(for: tool)
                        }
                    }
            } else {
                button
            }
        }
        .frame(width: width, height: Self.barHeight)
        .allowsHitTesting(!isDropSlot)
        .accessibilityHidden(isDropSlot)
    }

    private func pinnedToolGesture(for tool: CodyNovaPinnedTool, geometry: CodyNovaBarGeometry) -> some Gesture {
        LongPressGesture(minimumDuration: CodyMotion.longPressDuration,
                         maximumDistance: CodyMotion.longPressAllowableMovement)
            .sequenced(before: DragGesture(minimumDistance: 0, coordinateSpace: .global))
            .updating($pinLift) { value, lift, transaction in
                guard case .second(true, let drag) = value, !isScrubbing, pinDragState.draggingTool == nil else { return }
                let translation = drag?.translation ?? .zero
                let index = drag.flatMap {
                    pinnedToolInsertion(at: $0.location, translation: translation, tool: tool, geometry: geometry)
                }
                if lift?.tool != tool || lift?.insertionIndex != index {
                    transaction.animation = CodyMotion.resolved(CodyMotion.quick, reduceMotion: reduceMotion)
                }
                lift = PinLift(tool: tool, translation: translation, insertionIndex: index)
            }
            .onEnded { value in
                guard !isScrubbing, pinDragState.draggingTool == nil else { return }
                guard case .second(true, let drag) = value else { return }
                suppressesTabTap = true
                releaseTabTapSuppression()
                let offset = drag?.translation ?? .zero
                let row = geometry.row(count: allDestinations.count)
                if let drag, drag.location.y > row.maxY, offset.height > 28, offset.height > abs(offset.width) {
                    unpin(tool)
                } else if let drag, let index = pinnedToolInsertion(at: drag.location, translation: offset,
                                                                    tool: tool, geometry: geometry) {
                    tabStore.pin(tool, at: index)
                } else if hypot(offset.width, offset.height) < CodyMotion.longPressAllowableMovement {
                    unpinMenuTool = tool
                }
            }
    }

    private func pinnedToolInsertion(at point: CGPoint, translation: CGSize, tool: CodyNovaPinnedTool,
                                     geometry: CodyNovaBarGeometry) -> Int? {
        let pinned = tabStore.pinnedTools
        guard canStartScrub(translation), let source = pinned.firstIndex(of: tool),
              case .insertion(let index, _) = geometry.drop(at: point, pinnedCount: pinned.count, sourceIndex: source,
                                                           capacity: CodyNovaTabStore.maxPinnedCount) else { return nil }
        return index
    }

    private func unpinMenuButton(for tool: CodyNovaPinnedTool) -> some View {
        Button(role: .destructive) {
            unpinMenuTool = nil
            unpin(tool)
        } label: {
            Label("Unpin from Tab Bar", systemImage: "pin.slash")
                .padding(CodySpacing.md)
        }
    }

    private func unpin(_ tool: CodyNovaPinnedTool) {
        withAnimation(CodyMotion.resolved(CodyMotion.house, reduceMotion: reduceMotion)) {
            if selection == .tool(tool) { select(.home) }
            tabStore.unpin(tool)
        }
    }

    private var restingMaterialPill: some View {
        Capsule()
            .fill(colorScheme == .dark ? Color.white.opacity(0.13) : Color.black.opacity(0.075))
            .frame(minWidth: Self.restingPillMinWidth, maxWidth: Self.restingPillWidth)
            .frame(height: Self.restingPillHeight)
    }

    private var scrubbingDroplet: some View {
        Group {
            if #available(iOS 26.0, *), !MacOS27GlassWorkaround.isActive, !reduceTransparency {
                Color.clear
                    .frame(width: Self.scrubbingBallSize, height: Self.scrubbingBallSize)
                    .glassEffect(.regular.interactive(), in: .circle)
            } else {
                Circle()
                    .fill(colorScheme == .dark ? Color.white.opacity(0.18) : Color.black.opacity(0.08))
                    .overlay { Circle().strokeBorder(CodyColors.borderDefault, lineWidth: 1) }
                    .frame(width: Self.scrubbingBallSize, height: Self.scrubbingBallSize)
            }
        }
    }

    private func scrubGesture(items: [CodyNovaDestination], geometry: CodyNovaBarGeometry) -> some Gesture {
        DragGesture(minimumDistance: 10, coordinateSpace: .named("novaTabBarSpace"))
            .updating($scrubTracking) { value, tracking, _ in
                guard pinLift == nil, pinDragState.draggingTool == nil else { return }
                if tracking || canStartScrub(value.translation) { tracking = true }
            }
            .onChanged { value in
                guard pinLift == nil, pinDragState.draggingTool == nil else { return }
                if !isScrubbing {
                    guard canStartScrub(value.translation) else { return }
                    isScrubbing = true
                    suppressesTabTap = true
                    scrubFeedback.prepare()
                }
                guard let index = geometry.nearestSlot(to: value.location.x, count: items.count) else { return }
                let first = geometry.slot(at: 0, count: items.count).midX
                let last = geometry.slot(at: items.count - 1, count: items.count).midX
                scrubX = min(max(value.location.x, min(first, last)), max(first, last))
                let target = items[index]
                if target != scrubHoveredDestination {
                    scrubHoveredDestination = target
                    scrubFeedback.selectionChanged()
                }
            }
            .onEnded { value in
                guard isScrubbing else { return }
                let index = geometry.nearestSlot(to: value.location.x, count: items.count)
                let target = index.map { items[$0] }
                finishScrub(select: pinLift == nil && pinDragState.draggingTool == nil ? target : nil)
            }
    }

    private func canStartScrub(_ translation: CGSize) -> Bool {
        abs(translation.width) >= 10 && abs(translation.width) >= abs(translation.height)
    }

    private func finishScrub(select target: CodyNovaDestination?) {
        withAnimation(CodyMotion.resolved(CodyMotion.house, reduceMotion: reduceMotion)) {
            isScrubbing = false
            scrubHoveredDestination = nil
        }
        if let target, target != selection { select(target) }
        releaseTabTapSuppression()
    }

    private func releaseTabTapSuppression() {
        Task { @MainActor in
            await Task.yield()
            if !isScrubbing { suppressesTabTap = false }
        }
    }

    private func select(_ dest: CodyNovaDestination) {
        if let onSelectDestination {
            onSelectDestination(dest)
        } else {
            withAnimation(CodyMotion.resolved(CodyMotion.house, reduceMotion: reduceMotion)) {
                selection = dest
            }
        }
    }

    @ViewBuilder
    private func tabIcon(for dest: CodyNovaDestination, selected: Bool) -> some View {
        switch dest {
        case .home:
            CodyIconView(selected ? .homeFilled : .home, size: 29)
        case .tool(let tool):
            CodyIconView(systemName: selected ? tool.selectedIconName : tool.iconName, size: 29)
        case .more:
            CodyIconView(selected ? .moreFilled : .more, size: 28)
        }
    }

    private func accessibilityLabel(for dest: CodyNovaDestination) -> Text {
        switch dest {
        case .home: Text("Home")
        case .tool(let tool): Text(tool.title)
        case .more: Text("More")
        }
    }
}

/// A single calm dock surface. The bar is deliberately **not** Liquid Glass:
/// only the scrubbing ball uses the system glass material.
struct CodyNovaBarSurface: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background {
                Capsule()
                    .fill(CodySettingsHairline.cardFill)
                    .shadow(color: .black.opacity(0.10), radius: 18, y: 6)
            }
            .overlay {
                Capsule()
                    .strokeBorder(CodySettingsHairline.strokeColor, lineWidth: 1)
                    .allowsHitTesting(false)
            }
    }
}

/// One system material for the whole dock, with Cody's own glyphs and tint.
struct CodyNovaGlassCapsule: ViewModifier {
    let reduceTransparency: Bool

    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(iOS 26.0, *), !MacOS27GlassWorkaround.isActive, !reduceTransparency {
            content.glassEffect(.regular, in: .capsule)
        } else if reduceTransparency {
            content.background(CodyColors.bgSecondary, in: Capsule())
        } else {
            content.background {
                Capsule().fill(.thinMaterial)
                    .overlay { Capsule().strokeBorder(CodyColors.borderDefault, lineWidth: 1) }
            }
        }
    }
}

private struct PinnedTabEditingMotion: ViewModifier {
    let isEditing: Bool
    let reversed: Bool

    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(iOS 17.0, *), isEditing {
            content.phaseAnimator(reversed ? [3.0, -3.0] : [-3.0, 3.0]) { view, angle in
                view.rotationEffect(.degrees(angle))
            } animation: { _ in .easeInOut(duration: 0.18) }
        } else {
            content
        }
    }
}

/// The cutout and its mark share a single corner frame. The cutout lets the
/// tab surface show through around the mark in both color schemes.
private struct CodyTabActivityMark: ViewModifier {
    let activity: SubAgentActivity?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let markSize: CGFloat = 8
    private let cutoutSize: CGFloat = 12

    func body(content: Content) -> some View {
        content
            .mask(alignment: .topTrailing) {
                Rectangle()
                    .overlay(alignment: .topTrailing) {
                        Circle()
                            .frame(width: cutoutSize, height: cutoutSize)
                            .opacity(activity == nil ? 0 : 1)
                            .blendMode(.destinationOut)
                    }
                    .compositingGroup()
            }
            .overlay(alignment: .topTrailing) {
                if let activity {
                    mark(for: activity)
                        .frame(width: cutoutSize, height: cutoutSize)
                        .transition(.scale(scale: 0.65).combined(with: .opacity))
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }
    }

    @ViewBuilder
    private func mark(for activity: SubAgentActivity) -> some View {
        switch activity {
        case .unread:
            Circle()
                .fill(CodyColors.iconAccent)
                .frame(width: markSize, height: markSize)
        case .failed:
            Image(systemName: "exclamationmark")
                .font(.system(size: markSize, weight: .bold))
                .foregroundStyle(CodyColors.statusErrorText)
        case .running:
            if reduceMotion {
                Image(systemName: "hourglass")
                    .font(.system(size: markSize, weight: .semibold))
                    .foregroundStyle(CodyColors.iconAccent)
            } else {
                ProgressView()
                    .tint(CodyColors.iconAccent)
                    .scaleEffect(0.5)
            }
        }
    }
}
