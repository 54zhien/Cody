import SwiftUI

private let shareLog = AppLogger(category: "Share")
private let draftLog = AppLogger(category: "DraftSession")

extension ContentView {
    // Apply app font scaling inside each column's hosting boundary.
    var splitLayout: some View {
        NavigationSplitView(columnVisibility: $columnVisibility) {
            sessionList(useNavigationLinks: false)
                .appFontScale()
        } detail: {
            novaTabShell {
                switch novaDestination {
                case .home: detailView
                case .more: novaExploreNavigation(isWide: true)
                case .tool(let tool): novaTool(tool, isWide: true)
                }
            }
            .appFontScale()
        }
    }

    var showNovaTabBar: Bool {
        !novaKeyboard.isVisible && !isSelecting && navigationPath.isEmpty
    }

    private var novaBottomClearance: CGFloat {
        showNovaTabBar ? CodyNovaTabBar.totalClearance : 0
    }

    private var novaSidebarHasUnread: Bool {
        let visibleRoute = isWideLayout ? selectedSessionId : currentStackSessionId
        let activeId = novaDestination == .home ? visibleRoute.flatMap { persistedSessionId(for: $0) } : nil
        return sidebarBadgeStore.unreadSessionIds.contains { $0 != activeId }
    }

    var stackLayout: some View {
        CodySidebarDrawer(
            isOpen: $isNovaDrawerOpen,
            edgeDragEnabled: !isSelecting && !novaKeyboard.isVisible && navigationPath.isEmpty
                && (novaDestination != .more || novaExplorePath.isEmpty),
            canStartEdgeDrag: { novaPinDragState.draggingTool == nil }
        ) {
            novaTabShell {
                novaDestinationContent
                    .accessibilityHidden(isNovaDrawerOpen)
            }
        } drawer: {
            novaDrawer
        }
    }

    private func novaTabShell<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content()
            .environment(\.novaSidebarHasUnread, novaSidebarHasUnread)
            .overlay(alignment: .bottom) {
                if showNovaTabBar {
                    CodyNovaTabBar(
                        selection: $novaDestination,
                        tabStore: novaTabStore,
                        pinDragState: novaPinDragState,
                        onSelectDestination: selectNovaDestination,
                        onReselect: { destination in
                            if destination == .more { novaExplorePath.removeAll() }
                            if destination == .home {
                                if isWideLayout { columnVisibility = .all } else { openNovaDrawer() }
                            }
                        }
                    )
                    .accessibilityHidden(isNovaDrawerOpen)
                    .allowsHitTesting(!isNovaDrawerOpen)
                    .transition(reduceMotion ? .identity : .move(edge: .bottom).combined(with: .opacity))
                }
            }
            .overlay {
                NovaToolDragOverlay(tabStore: novaTabStore, state: novaPinDragState)
            }
            .animation(CodyMotion.resolved(CodyMotion.house, reduceMotion: reduceMotion), value: showNovaTabBar)
    }

    @ViewBuilder
    private var novaDestinationContent: some View {
        switch novaDestination {
        case .home:
            NavigationStack(path: $navigationPath) {
                novaHostedChat(novaActiveSessionId)
                    .id(novaActiveSessionId)
                    .navigationDestination(for: String.self) { id in
                        novaHostedChat(id, isPushed: true)
                            .id(id)
                    }
            }
        case .more:
            novaExploreNavigation(isWide: false)
        case .tool(let tool):
            NavigationStack { novaTool(tool, isWide: false) }
                .id(tool)
        }
    }

    private func novaHostedChat(_ id: String, isPushed: Bool = false) -> some View {
        sessionChat(id)
            .environment(\.isNovaHostedChat, !isPushed)
            .environment(\.openNovaDrawer, isPushed ? nil : { openNovaDrawer() })
            .environment(\.novaNewChatAction, { startNewNovaChat() })
            .environment(\.novaTabBarBottomInset, !isPushed && showNovaTabBar
                         ? novaBottomClearance : 0)
            .onAppear {
                novaChatAppeared(id, isPushed: isPushed)
                shareLog.info("🔄SESSION stackNav APPEAR id=\(id)")
                HangDetector.mark("chat appear")
            }
            .onDisappear {
                shareLog.info("🔄SESSION stackNav DISAPPEAR id=\(id)")
                HangDetector.mark("chat disappear")
            }
    }

    private func novaExploreNavigation(isWide: Bool) -> some View {
        NavigationStack(path: $novaExplorePath) {
            NovaExploreView(
                tabStore: novaTabStore,
                pinDragState: novaPinDragState,
                bottomClearance: novaBottomClearance,
                isWide: isWide,
                transitionNamespace: novaExploreTransition,
                onReturnToChat: { selectNovaDestination(.home) },
                onOpenDrawer: isWide ? { columnVisibility = .all } : openNovaDrawer,
                onSelectTool: openExploreTool,
                onOpenSettings: { activeToolSheet = .settings }
            )
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: CodyNovaPinnedTool.self) { tool in
                if #available(iOS 18.0, *), !reduceMotion {
                    novaTool(tool, isWide: isWide)
                        .navigationTransition(.zoom(sourceID: tool.rawValue, in: novaExploreTransition))
                } else {
                    novaTool(tool, isWide: isWide)
                }
            }
        }
    }

    private func openExploreTool(_ tool: CodyNovaPinnedTool) {
        switch tool {
        case .terminal, .browser:
            selectNovaDestination(.tool(tool))
        case .alarms where alarmkit_is_usable():
            selectNovaDestination(.tool(tool))
        default:
            novaExplorePath.append(tool)
        }
    }

    private func novaTool(_ tool: CodyNovaPinnedTool, isWide: Bool) -> some View {
        let clearance = novaBottomClearance
        return Group {
            if tool == .files {
                NovaFilesTabView(bottomClearance: clearance)
            } else {
                novaToolContent(tool)
                    .modifier(NovaBottomScrollEdgeHost(clearance: clearance))
            }
        }
        .modifier(NovaDestinationToolbar(onOpenDrawer: isWide ? nil : openNovaDrawer))
    }

    @ViewBuilder
    private func novaToolContent(_ tool: CodyNovaPinnedTool) -> some View {
        switch tool {
        case .skills: SkillsManagementView()
        case .mcp: MCPIntegrationsView()
        case .agentTools: ToolsSettingsView()
        case .subAgents: HelperSettingsView(showsRunActivity: true)
        case .soul: SoulSettingsView()
        case .memory: MemoryManagementView()
        case .providers: ProviderInstancesView()
        case .usage: UsageStatsView()
        case .alarms:
            Text("Alarms are unavailable on this device.")
                .font(CodyTypography.bodyMedium)
                .foregroundStyle(CodyColors.textSecondary)
                .multilineTextAlignment(.center)
                .padding(CodySpacing.lg)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(CodyColors.bgCanvas)
                .navigationTitle(tool.title)
        case .files, .terminal, .browser:
            EmptyView()
        }
    }

    @ViewBuilder
    private var detailView: some View {
        if let id = selectedSessionId {
            sessionChat(id)
                .id(id)
                .environment(\.novaTabBarBottomInset, novaBottomClearance)
                .onAppear {
                    let localId = Self.remoteSessionRoute(id) == nil ? persistedSessionId(for: id) : nil
                    AIChatViewModel.activeSessionId = localId
                    if let localId { SessionBadgeStore.shared.remove(.unread, for: localId) }
                    AlwaysOnController.shared.chatSelectionChanged(to: id)
                    draftLog.info("🔑DRAFT detailView APPEAR id=\(id) effectiveId=\(localId ?? "nil") isDraft=\(Self.isNewSessionId(id))")
                }
                .onDisappear {
                    draftLog.info("🔑DRAFT detailView DISAPPEAR id=\(id)")
                }
        } else {
            VStack(spacing: CodySpacing.md) {
                CodyListIconBadge(systemImage: "bubble.left.and.bubble.right", tint: .neutral)
                Text("No Conversation Selected")
                    .font(CodyTypography.titleLarge)
                    .foregroundStyle(CodyColors.textPrimary)
                Text("Select a conversation or start a new one")
                    .font(CodyTypography.bodyMedium)
                    .foregroundStyle(CodyColors.textSecondary)
            }
            .multilineTextAlignment(.center)
            .padding(CodySpacing.xxl)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(CodyColors.bgCanvas)
        }
    }

    @ViewBuilder
    private func sessionChat(_ id: String) -> some View {
        if let remote = Self.remoteSessionRoute(id) {
            AIChatView(sessionId: remote.sessionId, remoteDeviceId: remote.deviceId)
        } else {
            // The host's .id remains the draft route after persistence, so
            // the existing StateObject stays mounted. Pass the real ID so a
            // later appearance can recover the same VM from the cache.
            AIChatView(sessionId: persistedSessionId(for: id),
                       draftId: Self.isNewSessionId(id) ? id : nil,
                       initialGroupId: Self.extractGroupId(from: id))
        }
    }
}

private struct NovaToolDragOverlay: View {
    let tabStore: CodyNovaTabStore
    @ObservedObject var state: CodyNovaPinDragState

    var body: some View {
        if let tool = state.draggingTool {
            GeometryReader { geometry in
                let origin = geometry.frame(in: .global).origin
                if let flight = state.flight {
                    TimelineView(.animation) { context in
                        let progress = flight.progress(at: context.date)
                        let point = flight.location(at: progress)
                        CodyIconView(systemName: tool.iconName, size: 27)
                            .foregroundStyle(CodyColors.iconPrimary)
                            .rotationEffect(.degrees(Double(1 - progress) * (flight.end.x < flight.start.x ? -8 : 8)))
                            .scaleEffect(0.92 + 0.08 * progress)
                            .position(x: point.x - origin.x, y: point.y - origin.y)
                    }
                    .opacity(state.revealsLandingIcon ? 0 : 1)
                    .task(id: flight.id) {
                        do {
                            let elapsed = Date().timeIntervalSince(flight.beganAt)
                            try await Task.sleep(for: .seconds(max(0, flight.handoffDelay - elapsed)))
                            state.revealLandingIcon(id: flight.id)
                            let remaining = CodyNovaPinFlight.duration - Date().timeIntervalSince(flight.beganAt)
                            try await Task.sleep(for: .seconds(max(0, remaining)))
                            state.finishFlight(id: flight.id)
                        } catch {
                            // The page or window geometry changed during the flight.
                        }
                    }
                } else {
                    NovaToolDragPreview(
                        tool: tool,
                        isPinned: tabStore.isPinned(tool),
                        hovering: state.isHoveringTabBar,
                        sourceFrame: state.sourceFrame,
                        iconOffset: state.sourceIconOffset,
                        returnFrame: state.returnFrame,
                        origin: origin,
                        position: state.position
                    )
                }
            }
            .ignoresSafeArea()
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }
}

private struct NovaToolDragPreview: View {
    let tool: CodyNovaPinnedTool
    let isPinned: Bool
    let hovering: Bool
    let sourceFrame: CGRect
    let iconOffset: CGSize
    let returnFrame: CGRect?
    let origin: CGPoint
    @ObservedObject var position: CodyNovaDragPosition
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let width = max(1, sourceFrame.width)
        let height = max(1, sourceFrame.height)
        let anchor = UnitPoint(x: 0.5 + iconOffset.width / width, y: 0.5 + iconOffset.height / height)
        let center = returnFrame.map { CGPoint(x: $0.midX, y: $0.midY) } ?? position.cardCenter

        ZStack {
            NovaExploreCardBody(tool: tool, isPinned: isPinned)
                .frame(width: width)
                .scaleEffect(hovering ? 0.28 : (reduceMotion || returnFrame != nil ? 1 : 1.035), anchor: anchor)
                .opacity(hovering ? 0 : 1)
                .shadow(color: .black.opacity(0.20), radius: 16, y: 8)

            CodyIconView(systemName: tool.iconName, size: 27)
                .foregroundStyle(CodyColors.iconPrimary)
                .scaleEffect(hovering ? 0.92 : 0.68)
                .opacity(hovering ? 1 : 0)
                .offset(iconOffset)
        }
        .animation(CodyMotion.resolved(CodyMotion.quick, reduceMotion: reduceMotion), value: hovering)
        .position(x: center.x - origin.x, y: center.y - origin.y)
    }
}

private struct NovaDestinationToolbar: ViewModifier {
    let onOpenDrawer: (() -> Void)?

    func body(content: Content) -> some View {
        content.toolbar {
            if let onOpenDrawer {
                ToolbarItem(placement: .topBarLeading) {
                    Button(action: onOpenDrawer) {
                        CodyDrawerGlyph(size: 23)
                    }
                    .modifier(CodyDrawerAccessibility())
                }
            }
        }
    }
}

/// Adds top and bottom scroll-edge effects to Nova tool destinations.
struct NovaBottomScrollEdgeHost: ViewModifier {
    let clearance: CGFloat

    func body(content: Content) -> some View {
        content
            .modifier(CodyTopScrollEdgeHostModifier(extraHeight: CodyMetrics.Conversation.topFadeExtraHeight))
            .modifier(CodyBottomScrollEdgeHost(clearance: clearance))
    }
}
