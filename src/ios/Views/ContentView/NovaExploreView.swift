import SwiftUI
import UIKit

struct NovaExploreView: View {
    @ObservedObject var tabStore: CodyNovaTabStore
    @ObservedObject var pinDragState: CodyNovaPinDragState
    let bottomClearance: CGFloat
    let isWide: Bool
    let transitionNamespace: Namespace.ID
    let onOpenDrawer: () -> Void
    let onSelectTool: (CodyNovaPinnedTool) -> Void
    let onOpenSettings: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.scenePhase) private var scenePhase
    @State private var searchText = ""
    @State private var showsPinLimit = false
    @State private var pinDragTool: CodyNovaPinnedTool?
    @State private var pinDragID: UUID?
    @State private var pinDragPoint: CGPoint = .zero
    @State private var pinDragOrigin: CGPoint = .zero
    @FocusState private var searchFocused: Bool

    private var columns: [GridItem] {
        let count = dynamicTypeSize.isAccessibilitySize ? 1 : (isWide ? 3 : 2)
        return Array(repeating: GridItem(.flexible(), spacing: 12), count: count)
    }

    private var isSearching: Bool { searchFocused || !searchText.isEmpty }

    private var matchingTools: [CodyNovaPinnedTool] {
        let order = pinDragState.previewOrder ?? tabStore.exploreOrder
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return order }
        return order.filter { tool in
            return tool.localizedTitle.localizedStandardContains(query)
                || tool.titleKey.localizedStandardContains(query)
                || tool.rawValue.localizedStandardContains(query)
        }
    }

    var body: some View {
        let isDraggingCard = pinDragState.draggingTool != nil
        Group {
            if #available(iOS 26.0, *), !MacOS27GlassWorkaround.isActive {
                exploreScrollContent
                    .modifier(CodyTopScrollEdgeHostModifier(extraHeight: CodyControlHeight.standard))
                    .scrollEdgeEffectStyle(.soft, for: .bottom)
                    .safeAreaBar(edge: .top, spacing: 0) {
                        header
                    }
                    .safeAreaBar(edge: .bottom, spacing: 0) {
                        footer
                            .opacity(isDraggingCard ? 0 : 1)
                            .allowsHitTesting(!isDraggingCard)
                            .padding(.bottom, bottomClearance)
                            .animation(CodyMotion.resolved(CodyMotion.quick, reduceMotion: reduceMotion), value: isDraggingCard)
                    }
            } else {
                exploreScrollContent
                    .safeAreaInset(edge: .top, spacing: 0) {
                        header
                    }
                    .safeAreaInset(edge: .bottom, spacing: 0) {
                        footer
                            .opacity(isDraggingCard ? 0 : 1)
                            .allowsHitTesting(!isDraggingCard)
                            .padding(.bottom, bottomClearance)
                            .background(alignment: .top) {
                                VStack(spacing: 0) {
                                    CodyEdgeFadeBar(direction: .bottom, height: CodyMetrics.Conversation.bottomFadeHeight)
                                    CodyColors.bgCanvas
                                }
                                .offset(y: -CodyMetrics.Conversation.bottomFadeHeight)
                                .ignoresSafeArea(edges: .bottom)
                                .allowsHitTesting(false)
                            }
                            .animation(CodyMotion.resolved(CodyMotion.quick, reduceMotion: reduceMotion), value: isDraggingCard)
                    }
            }
        }
        .background(CodyColors.bgCanvas.ignoresSafeArea())
        .overlay { pinDragPreview }
        .overlay(alignment: .bottom) {
            if let replacing = pinDragState.replacingTool, !pinDragState.isFlying {
                pinFeedback(Text("Replace \(replacing.localizedTitle)"))
            } else if pinDragState.isDropBarFull {
                pinFeedback(Text("Tab bar is full. Unpin a tool to make room."))
            }
        }
        .alert("Tab bar is full", isPresented: $showsPinLimit) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Unpin a tool to make room.")
        }
        .onChange(of: scenePhase) { phase in
            if phase != .active { pinDragState.reset() }
        }
        .onChange(of: pinDragState.draggingTool) { tool in
            if tool == nil { resetPinDrag() }
        }
        .onDisappear { pinDragState.reset() }
    }

    private func pinFeedback(_ label: Text) -> some View {
        label
            .font(CodyTypography.bodySmall)
            .foregroundStyle(CodyColors.textPrimary)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(CodyColors.bgPrimary, in: Capsule())
            .padding(.horizontal, 16)
            .padding(.bottom, bottomClearance + 12)
            .allowsHitTesting(false)
            .transition(.opacity)
    }

    private var exploreScrollContent: some View {
        ScrollView {
            let tools = matchingTools
            if isSearching {
                HStack {
                    Text("Search Results")
                        .font(CodyTypography.titleSmall)
                        .accessibilityAddTraits(.isHeader)
                    Spacer()
                    Button("Done") {
                        searchText = ""
                        searchFocused = false
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, CodySpacing.sm)
                .transition(.opacity.combined(with: .offset(y: reduceMotion ? 0 : -8)))
            }
            if tools.isEmpty {
                Text("No matching tools")
                    .font(CodyTypography.bodyMedium)
                    .foregroundStyle(CodyColors.textSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(.top, CodySpacing.xl)
            } else {
                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(Array(tools.enumerated()), id: \.element) { index, tool in
                        toolCard(tool, index: index)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, CodySpacing.sm)
                .padding(.bottom, CodySpacing.lg)
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .scrollDisabled(pinDragTool != nil)
        .animation(CodyMotion.resolved(CodyMotion.quick, reduceMotion: reduceMotion), value: isSearching)
    }

    private var header: some View {
        HStack {
            headerButton("Open sidebar", action: onOpenDrawer) {
                CodyDrawerGlyph(size: 24)
            }
            .modifier(CodyDrawerAccessibility())
            Spacer()
            headerButton("Settings", action: onOpenSettings) {
                CodyIconView(.settings, size: 25)
                    .foregroundStyle(CodyColors.iconPrimary)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, CodySpacing.xsPlus)
    }

    /// Apple HIG standard 44×44pt circular Liquid Glass control button (iOS 26+),
    /// with elevated hairline-bordered circle fallback on earlier systems.
    private func headerButton<Glyph: View>(
        _ title: LocalizedStringKey,
        action: @escaping () -> Void,
        @ViewBuilder glyph: () -> Glyph
    ) -> some View {
        Button {
            searchFocused = false
            action()
        } label: {
            glyph()
                .frame(width: CodyControlHeight.standard, height: CodyControlHeight.standard)
                .modifier(NovaExploreGlassCircle(reduceTransparency: reduceTransparency))
        }
        .buttonStyle(CodyPressableButtonStyle())
        .accessibilityLabel(Text(title))
    }

    private func toolCard(_ tool: CodyNovaPinnedTool, index: Int) -> some View {
        let isPinned = tabStore.isPinned(tool)
        let isBeingDragged = pinDragState.draggingTool == tool
        let isJiggling = pinDragState.draggingTool != nil && !isBeingDragged

        return NovaExploreCardBody(tool: tool, isPinned: isPinned)
            .opacity(isBeingDragged ? 0.0 : 1.0)
            .background {
                if isBeingDragged {
                    RoundedRectangle(cornerRadius: 22)
                        .strokeBorder(CodyColors.borderDefault, style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
                }
            }
            .modifier(ComposerZoomSourceModifier(id: tool.rawValue, namespace: transitionNamespace))
            .rotationEffect(.degrees(isJiggling ? (index.isMultiple(of: 2) ? -1.1 : 1.1) : 0))
            .animation(CodyMotion.resolved(CodyMotion.quick, reduceMotion: reduceMotion), value: isBeingDragged)
            .animation(CodyMotion.resolved(CodyMotion.quick, reduceMotion: reduceMotion), value: isJiggling)
            .onTapGesture {
                guard pinDragState.draggingTool == nil, pinDragTool == nil else { return }
                searchFocused = false
                onSelectTool(tool)
            }
            .gesture(pinGesture(for: tool))
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isButton)
            .accessibilityLabel(Text(tool.title))
            .accessibilityValue(isPinned ? Text("Pinned") : Text(""))
            .accessibilityAction {
                searchFocused = false
                onSelectTool(tool)
            }
            .accessibilityAction(named: isPinned ? Text("Unpin from Tab Bar") : Text("Pin to Tab Bar")) {
                withAnimation(CodyMotion.resolved(CodyMotion.house, reduceMotion: reduceMotion)) {
                    if !tabStore.togglePin(tool) { showsPinLimit = true }
                }
            }
    }

    // MARK: - Explore pin drag

    private var activeWindow: UIWindow? {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first { $0.activationState == .foregroundActive }?
            .windows.first(where: \.isKeyWindow)
    }

    private var pinPreviewWidth: CGFloat {
        let count = CGFloat(columns.count)
        return max(120, (UIScreen.main.bounds.width - 32 - 12 * (count - 1)) / count)
    }

    /// Long press + drag in one SwiftUI sequence. The pin geometry stays the
    /// single source of truth; only the finger location is fed to it.
    private func pinGesture(for tool: CodyNovaPinnedTool) -> some Gesture {
        LongPressGesture(minimumDuration: 0.35)
            .sequenced(before: DragGesture(minimumDistance: 0, coordinateSpace: .global))
            .onChanged { value in
                guard case .second(true, let drag?) = value else { return }
                if pinDragTool == nil {
                    beginPinDrag(tool, at: drag.startLocation)
                }
                guard pinDragID != nil else { return }
                pinDragPoint = drag.location
                updatePinDrag(drag.location)
            }
            .onEnded { value in
                guard pinDragID != nil else { return }
                var point = pinDragPoint
                if case .second(_, let drag) = value, let drag {
                    point = drag.location
                }
                endPinDrag(at: point)
            }
    }

    private func beginPinDrag(_ tool: CodyNovaPinnedTool, at point: CGPoint) {
        guard pinDragTool == nil, !isSearching else { return }
        guard let id = pinDragState.begin(tool: tool, order: tabStore.exploreOrder,
                                          allowsReordering: true) else { return }
        searchFocused = false
        pinDragTool = tool
        pinDragID = id
        pinDragOrigin = point
        pinDragPoint = point
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }

    private func updatePinDrag(_ point: CGPoint) {
        guard let id = pinDragID, let window = activeWindow else { return }
        _ = pinDragState.update(id: id, location: point, in: window,
                                pinned: tabStore.pinnedTools, reduceMotion: reduceMotion)
    }

    private func endPinDrag(at point: CGPoint) {
        guard let id = pinDragID else { resetPinDrag(); return }
        if let window = activeWindow {
            pinDragState.performDrop(id: id, at: point, in: window, store: tabStore,
                                     reduceMotion: reduceMotion)
        }
        pinDragState.finishDrag(id: id)
        resetPinDrag()
    }

    private func resetPinDrag() {
        pinDragTool = nil
        pinDragID = nil
    }

    @ViewBuilder
    private var pinDragPreview: some View {
        ZStack(alignment: .topLeading) {
            if let tool = pinDragTool {
                let tilt = max(-5, min(5, (pinDragPoint.x - pinDragOrigin.x) / 28))
                NovaExploreCardBody(tool: tool, isPinned: tabStore.isPinned(tool))
                    .frame(width: pinPreviewWidth, height: 108)
                    .scaleEffect(1.05)
                    .rotationEffect(.degrees(tilt))
                    .shadow(color: .black.opacity(0.18), radius: 22, y: 10)
                    .position(x: pinDragPoint.x, y: pinDragPoint.y - 48)
                    .allowsHitTesting(false)
                    .transition(.opacity)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .animation(CodyMotion.resolved(CodyMotion.quick, reduceMotion: reduceMotion), value: pinDragTool)
    }

    private var footer: some View {
        VStack(spacing: CodySpacing.xsPlus) {
            HStack(spacing: CodySpacing.sm) {
                CodyIconView(.search, size: 23)
                    .foregroundStyle(CodyColors.iconPrimary)
                    .frame(width: 36)
                    .accessibilityHidden(true)

                TextField("Search", text: $searchText)
                    .font(CodyTypography.bodyMedium)
                    .foregroundStyle(CodyColors.textPrimary)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .submitLabel(.search)
                    .focused($searchFocused)
                    .onSubmit { searchFocused = false }

                if searchText.isEmpty {
                    Color.clear.frame(width: 36)
                        .accessibilityHidden(true)
                } else {
                    Button { searchText = "" } label: {
                        CodyIconView(.close, size: 16)
                            .foregroundStyle(CodyColors.iconSecondary)
                            .frame(width: 36, height: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(CodyPressableButtonStyle())
                    .accessibilityLabel("Clear search")
                }
            }
            .padding(.horizontal, CodySpacing.sm)
            .frame(height: 48)
            .modifier(NovaExploreGlassCapsule(reduceTransparency: reduceTransparency))
        }
        .padding(.horizontal, 16)
        .padding(.top, CodySpacing.xs)
        .padding(.bottom, CodySpacing.xsPlus)
    }
}

/// Card shown in the Explore grid.
struct NovaExploreCardBody: View {
    let tool: CodyNovaPinnedTool
    let isPinned: Bool

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 22, style: .continuous)
        VStack(alignment: .leading, spacing: CodySpacing.sm) {
            HStack(alignment: .firstTextBaseline, spacing: CodySpacing.xs) {
                Text(tool.title)
                    .font(CodyTypography.titleSmall)
                    .foregroundStyle(CodyColors.textPrimary)
                    .multilineTextAlignment(.leading)
                    .lineLimit(2)
                Spacer(minLength: 0)
                if isPinned {
                    Circle()
                        .fill(tool.exploreGlyphColor)
                        .frame(width: 6, height: 6)
                        .accessibilityHidden(true)
                }
            }

            Spacer(minLength: 0)

            CodyExploreIconView(tool.exploreColorIcon, size: 34)
                .accessibilityHidden(true)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .frame(height: 108, alignment: .topLeading)
        .background {
            shape.fill(CodySettingsHairline.cardFill)
                .shadow(color: .black.opacity(0.04), radius: 10, y: 4)
        }
        .overlay {
            shape.strokeBorder(CodySettingsHairline.strokeColor, lineWidth: 1)
                .allowsHitTesting(false)
        }
        .contentShape(shape)
    }
}

private struct NovaExploreGlassCircle: ViewModifier {
    let reduceTransparency: Bool

    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(iOS 26.0, *), !MacOS27GlassWorkaround.isActive, !reduceTransparency {
            content
                .glassEffect(.regular.interactive(), in: .circle)
                .contentShape(Circle())
        } else {
            content
                .background(CodySettingsHairline.cardFill, in: Circle())
                .overlay {
                    Circle().strokeBorder(CodySettingsHairline.strokeColor, lineWidth: 1)
                        .allowsHitTesting(false)
                }
                .contentShape(Circle())
        }
    }
}

private struct NovaExploreGlassCapsule: ViewModifier {
    let reduceTransparency: Bool

    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(iOS 26.0, *), !MacOS27GlassWorkaround.isActive, !reduceTransparency {
            content
                .glassEffect(.regular.interactive(), in: .capsule)
                .contentShape(Capsule())
        } else {
            content
                .background(CodySettingsHairline.cardFill, in: Capsule())
                .overlay {
                    Capsule().strokeBorder(CodySettingsHairline.strokeColor, lineWidth: 1)
                        .allowsHitTesting(false)
                }
                .contentShape(Capsule())
        }
    }
}
