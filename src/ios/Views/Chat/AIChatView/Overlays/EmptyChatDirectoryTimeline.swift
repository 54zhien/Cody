//
//  EmptyChatDirectoryTimeline.swift
//  Cody - chat page (AIChatView)
//
//  Onboarding shown in an empty New Chat: the /var/cody directory layout.
//
//  Map of the AIChatView files: AIChatView/AIChatView.swift.
//

import SwiftUI

struct NovaChatGreeting: View {
    let onSelect: (String) -> Void

    @State private var soul = SoulStore.cachedMetadata
    @State private var isExpanded = false
    @State private var collapsedHeight: CGFloat = 0

    var body: some View {
        GeometryReader { geometry in
            Group {
                if isExpanded {
                    ViewThatFits(in: .vertical) {
                        expandedGreeting
                            .padding(.top, expandedTopInset(availableHeight: geometry.size.height))
                            .fixedSize(horizontal: false, vertical: true)
                        ScrollView {
                            expandedGreeting
                                .padding(.top, expandedTopInset(availableHeight: geometry.size.height))
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                } else {
                    ViewThatFits(in: .vertical) {
                        collapsedGreeting
                            .fixedSize(horizontal: false, vertical: true)
                        ScrollView {
                            collapsedGreeting
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
                }
            }
            .frame(maxWidth: 420)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .onPreferenceChange(CollapsedGreetingHeightKey.self) { height in
            if height > 0 { collapsedHeight = height }
        }
        .onReceive(NotificationCenter.default.publisher(for: .soulMdChanged)) { _ in
            soul = SoulStore.cachedMetadata
        }
    }

    private var introduction: some View {
        VStack(spacing: CodySpacing.xxl) {
            Group {
                if soul.icon.isEmpty {
                    CodyIconView(.sparkles, size: 28)
                        .foregroundStyle(CodyColors.iconPrimary)
                } else {
                    SoulIconView(icon: soul.icon, size: soul.iconIsImage ? 52 : 26, cornerRadius: 26)
                }
            }
            .frame(width: 52, height: 52)
            .background(Circle().fill(CodyColors.bgElevatedPrimary))
            .clipShape(Circle())
            .overlay { Circle().strokeBorder(CodyColors.borderLight, lineWidth: 1) }
            .accessibilityHidden(true)

            VStack(spacing: CodySpacing.xs) {
                Text(AppLocalized("Welcome to Cody 👋"))
                    .font(CodyTypography.headlineSmall)
                    .foregroundStyle(CodyColors.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                if !soul.name.isEmpty && soul.name != SoulMetadata.default.name {
                    Text(soul.name)
                        .font(CodyTypography.bodySmall)
                        .foregroundStyle(CodyColors.textSecondary)
                }
            }

            Text(AppLocalized("Choose a starting point, or write your own message."))
                .font(CodyTypography.bodySmall)
                .foregroundStyle(CodyColors.textSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .multilineTextAlignment(.center)
    }

    private var collapsedGreeting: some View {
        VStack(spacing: CodySpacing.md) {
            introduction
            Button {
                withAnimation(.spring(response: 0.36, dampingFraction: 0.88)) {
                    isExpanded = true
                }
            } label: {
                ZStack(alignment: .top) {
                    ForEach(1..<starters.count, id: \.self) { depth in
                        RoundedRectangle(cornerRadius: CodyRadius.section, style: .continuous)
                            .fill(CodyColors.bgElevatedPrimary)
                            .overlay {
                                RoundedRectangle(cornerRadius: CodyRadius.section, style: .continuous)
                                    .strokeBorder(CodyColors.borderLight, lineWidth: CodySpacing.px)
                                    .allowsHitTesting(false)
                            }
                            .padding(.horizontal, CGFloat(depth) * CodySpacing.sm)
                            .padding(.top, CGFloat(depth) * CodySpacing.sm)
                    }

                    starterCard(starters[0], disclosureSymbol: "chevron.down")
                }
                .padding(.bottom, CodySpacing.xxl)
                .contentShape(Rectangle())
            }
            .buttonStyle(CodyPressableButtonStyle())
            .accessibilityLabel(AppLocalized("Show all suggestions"))
            .accessibilityHint(AppLocalized("Expands to show all conversation starters"))
        }
        .padding(.vertical, CodySpacing.md)
        .background {
            GeometryReader { geometry in
                Color.clear.preference(key: CollapsedGreetingHeightKey.self, value: geometry.size.height)
            }
        }
    }

    private var expandedGreeting: some View {
        VStack(spacing: CodySpacing.md) {
            introduction

            VStack(spacing: CodySpacing.sm) {
                ForEach(starters) { starter in
                    Button {
                        select(starter)
                    } label: {
                        starterCard(starter)
                    }
                    .buttonStyle(CodyPressableButtonStyle())
                    .accessibilityHint(AppLocalized("Fills the message box with this prompt"))
                }
            }

            HStack {
                Spacer()
                Button {
                    withAnimation(.spring(response: 0.36, dampingFraction: 0.88)) {
                        isExpanded = false
                    }
                } label: {
                    Label(AppLocalized("Show less"), image: "cody_chevron_up")
                        .font(CodyTypography.labelSmall)
                        .foregroundStyle(CodyColors.textSecondary)
                }
                .buttonStyle(CodyPressableButtonStyle())
            }
            .padding(.top, CodySpacing.xxs)
        }
        .padding(.vertical, CodySpacing.md)
    }

    private func expandedTopInset(availableHeight: CGFloat) -> CGFloat {
        guard collapsedHeight > 0 else { return 0 }
        return max((availableHeight - collapsedHeight) / 2, 0)
    }

    private var starters: [NovaChatStarter] {
        [
            NovaChatStarter(
                id: "explain",
                title: AppLocalized("Explain"),
                subtitle: AppLocalized("Make a complex topic easier to understand."),
                symbol: "lightbulb",
                prompt: AppLocalized("Explain a topic in simple terms.")
            ),
            NovaChatStarter(
                id: "write",
                title: AppLocalized("Write & create"),
                subtitle: AppLocalized("Draft, revise, or brainstorm something new."),
                symbol: "square.and.pencil",
                prompt: AppLocalized("Help me draft or brainstorm an idea.")
            ),
            NovaChatStarter(
                id: "code",
                title: AppLocalized("Code & debug"),
                subtitle: AppLocalized("Find the cause and work toward a fix."),
                symbol: "chevron.left.forwardslash.chevron.right",
                prompt: AppLocalized("Help me debug this code. Explain the cause and suggest a fix.")
            ),
            NovaChatStarter(
                id: "plan",
                title: AppLocalized("Plan & organize"),
                subtitle: AppLocalized("Break an idea into clear, practical next steps."),
                symbol: "checklist",
                prompt: AppLocalized("Help me make a clear, practical plan.")
            ),
        ]
    }

    private func select(_ starter: NovaChatStarter) {
        withAnimation(.spring(response: 0.36, dampingFraction: 0.88)) {
            isExpanded = false
        }
        onSelect(starter.prompt)
    }

    private func starterCard(_ starter: NovaChatStarter, disclosureSymbol: String? = nil) -> some View {
        HStack(spacing: CodySpacing.md) {
            CodyIconView(systemName: starter.symbol, size: 21, fallbackWeight: .medium)
                .foregroundStyle(CodyColors.iconSecondary)
                .frame(width: CodySpacing.s48, height: CodySpacing.s48)
                .background {
                    RoundedRectangle(cornerRadius: CodyRadius.control, style: .continuous)
                        .fill(CodyColors.bgPrimary)
                }
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: CodySpacing.xxs) {
                Text(starter.title)
                    .font(CodyTypography.labelLarge)
                    .foregroundStyle(CodyColors.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                Text(starter.subtitle)
                    .font(CodyTypography.bodySmall)
                    .foregroundStyle(CodyColors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: CodySpacing.sm)

            if let disclosureSymbol {
                Image(systemName: disclosureSymbol)
                    .font(CodyTypography.labelSmall.weight(.semibold))
                    .foregroundStyle(CodyColors.iconSecondary)
                    .accessibilityHidden(true)
            }
        }
        .padding(CodySpacing.lg)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: CodyRadius.section, style: .continuous)
                .fill(CodyColors.bgElevatedPrimary)
        }
        .overlay {
            RoundedRectangle(cornerRadius: CodyRadius.section, style: .continuous)
                .strokeBorder(CodyColors.borderLight, lineWidth: CodySpacing.px)
                .allowsHitTesting(false)
        }
        .contentShape(RoundedRectangle(cornerRadius: CodyRadius.section, style: .continuous))
    }

    private struct NovaChatStarter: Identifiable {
        let id: String
        let title: String
        let subtitle: String
        let symbol: String
        let prompt: String
    }

    private struct CollapsedGreetingHeightKey: PreferenceKey {
        static var defaultValue: CGFloat = 0

        static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
            value = max(value, nextValue())
        }
    }
}

// MARK: - Empty Chat Directory Timeline

/// Onboarding view rendered in the center of a New Chat (no messages yet).
/// Shows the per-session vs cross-session directory layout under
/// `/var/cody/` as a 2-column folder grid so the user understands what's
/// available before typing.
///
/// Source-of-truth for the descriptions: AIChatViewModel.swift system-prompt
/// directory listing (`Shared directory /var/cody/ ...`). Keep them aligned
/// when either side changes.
struct EmptyChatDirectoryTimeline: View {
    var onBrowse: () -> Void
    @ScaledMetric(relativeTo: .caption) private var tipIconSize: CGFloat = 13

    var body: some View {
        VStack(alignment: .leading, spacing: CodySpacing.md) {
            HStack(spacing: CodySpacing.sm) {
                CodyIconView(.lightbulb, size: tipIconSize)
                    .foregroundStyle(CodyColors.iconSecondary)
                    .accessibilityHidden(true)
                Text("Workspace layout")
                    .font(CodyTypography.labelLarge)
                    .foregroundStyle(CodyColors.textPrimary)
                    .accessibilityAddTraits(.isHeader)
            }

            HStack(alignment: .top, spacing: CodySpacing.smPlus) {
                CodyListIconBadge(systemImage: "folder", tint: .neutral)
                Text("Each chat gets its own **workspace**, **attachments**, **offloads**, and **browser** folders — wiped when the session ends.")
                    .font(CodyTypography.bodySmall)
                    .foregroundStyle(CodyColors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack(alignment: .top, spacing: CodySpacing.smPlus) {
                CodyListIconBadge(systemImage: "folder.fill", tint: .blue)
                Text("All chats share **shared**, **skills**, **memory**, and **mounts** — persistent across sessions.")
                    .font(CodyTypography.bodySmall)
                    .foregroundStyle(CodyColors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack {
                Spacer()
                Button(action: onBrowse) {
                    HStack(spacing: CodySpacing.xsPlus) {
                        CodyIconView(systemName: "folder")
                            .font(CodyTypography.labelSmall.weight(.semibold))
                            .accessibilityHidden(true)
                        Text("Browse Chat Files")
                            .font(CodyTypography.labelMedium)
                    }
                    .foregroundStyle(CodyColors.textPrimary)
                    .padding(.horizontal, CodySpacing.md)
                    .frame(minHeight: CodyControlHeight.sm)
                    .background(Capsule().fill(CodyColors.interactiveSecondaryBg))
                    .overlay {
                        Capsule()
                            .strokeBorder(CodyColors.borderLight, lineWidth: CodySpacing.px)
                            .allowsHitTesting(false)
                    }
                    .contentShape(Capsule())
                }
                .buttonStyle(CodyPressableButtonStyle())
            }
            .padding(.top, CodySpacing.xxs)
        }
        .frame(maxWidth: 460, alignment: .leading)
        .modifier(CodyAgentCardModifier())
        .fixedSize(horizontal: false, vertical: true)
    }
}
