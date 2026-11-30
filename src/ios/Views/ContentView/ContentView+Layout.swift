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
            novaTabShell { destination in
                switch destination {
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

    /// Place the dock midway between the composer's bottom edge and the
    /// physical screen edge, instead of pinning it to the bottom safe area.
    private var novaBarDrop: CGFloat {
        max(0, (CodyDisplayGeometry.bottomSafeAreaInset - 8) / 2)
    }

    private var novaSidebarHasUnread: Bool {
        let visibleRoute = isWideLayout ? selectedSessionId : currentStackSessionId
        let activeId = novaDestination == .home ? visibleRoute.flatMap { persistedSessionId(for: $0) } : nil
        return sidebarBadgeStore.unreadSessionIds.contains { $0 != activeId }
    }

    var stackLayout: some View {
        CodySidebarDrawer(
            isOpen: $isNovaDrawerOpen,
            edgeDragEnabled: !isSelecting && navigationPath.isEmpty
                && (novaDestination != .more || novaExplorePath.isEmpty),
            canStartEdgeDrag: { novaPinDragState.draggingTool == nil }
        ) {
            novaTabShell { destination in
                novaDestinationContent(destination)
                    .accessibilityHidden(isNovaDrawerOpen)
            }
        } drawer: {
            novaDrawer
        }
    }

    private func novaTabShell<Content: View>(
        @ViewBuilder content: @escaping (CodyNovaDestination) -> Content
    ) -> some View {
        CodyNovaRouteHost(destination: $novaDestination) { destination in
            content(destination)
                .environment(\.novaSidebarHasUnread, novaSidebarHasUnread)
        } tabBar: { destination in
            if showNovaTabBar {
                CodyNovaTabBar(
                    selection: destination,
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
                .offset(y: novaBarDrop)
                .transition(reduceMotion ? .identity : .move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(CodyMotion.resolved(.easeInOut(duration: 0.30), reduceMotion: reduceMotion), value: showNovaTabBar)
    }

    @ViewBuilder
    private func novaDestinationContent(_ destination: CodyNovaDestination) -> some View {
        switch destination {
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

/// The destination changes only the page identity. The bar and its active
/// gesture remain attached to the same host and read the same binding.
private struct CodyNovaRouteHost<Page: View, Bar: View>: View {
    @Binding var destination: CodyNovaDestination
    @ViewBuilder let page: (CodyNovaDestination) -> Page
    @ViewBuilder let tabBar: (CodyNovaDestination) -> Bar

    var body: some View {
        page(destination).id(destination)
            .overlay(alignment: .bottom) { tabBar(destination) }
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
