//
//  EmptyChatDirectoryTimeline.swift
//  Cody - chat page (AIChatView)
//
//  Onboarding shown in an empty New Chat: the /var/cody directory layout.
//
//  Map of the AIChatView files: AIChatView/AIChatView.swift.
//

import SwiftUI
import UIKit

struct NovaChatGreeting: View {
    let onSelect: (String) -> Void

    @State private var soul = SoulStore.cachedMetadata
    @State private var isExpanded = false
    @State private var greetingHeight: CGFloat = 0
    @State private var cardHeights: [Int: CGFloat] = [:]

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var colorScheme

    /// How much of each card behind the front one stays visible in the stack.
    private let deckPeek: CGFloat = 10
    private let cardSpacing = CodySpacing.sm
    private let fallbackCardHeight: CGFloat = 84

    var body: some View {
        GeometryReader { geometry in
            ScrollView(.vertical) {
                VStack(spacing: CodySpacing.md) {
                    VStack(spacing: CodySpacing.md) {
                        greeting
                            .background { greetingHeightReader }
                        deck
                    }

                    if isExpanded {
                        showLessRow
                            .transition(.opacity)
                    }
                }
                .padding(.top, topInset(availableHeight: geometry.size.height))
                .padding(.bottom, CodySpacing.xl)
                .frame(maxWidth: 420)
                .frame(maxWidth: .infinity)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .onPreferenceChange(GreetingHeightKey.self) { height in
            guard height > 0, height != greetingHeight else { return }
            greetingHeight = height
        }
        .onPreferenceChange(StarterCardHeightKey.self) { heights in
            guard heights != cardHeights else { return }
            cardHeights = heights
        }
        .onReceive(NotificationCenter.default.publisher(for: .soulMdChanged)) { _ in
            soul = SoulStore.cachedMetadata
        }
    }

    // MARK: - Header

    private var greeting: some View {
        VStack(spacing: CodySpacing.md) {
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
        .frame(maxWidth: .infinity)
    }

    // MARK: - Stacked deck

    /// One view tree for both states: every card stays mounted, and expansion
    /// only changes its offset, scale and content opacity. The cards therefore
    /// slide out of the stack instead of a second list appearing in place.
    private var deck: some View {
        ZStack(alignment: .top) {
            ForEach(Array(starters.enumerated()), id: \.element.id) { index, starter in
                Button {
                    if isExpanded {
                        select(starter)
                    } else {
                        setExpanded(true)
                    }
                } label: {
                    starterCard(starter, index: index)
                }
                .buttonStyle(CodyPressableButtonStyle())
                .allowsHitTesting(isExpanded || index == 0)
                .accessibilityHidden(!isExpanded && index != 0)
                .accessibilityLabel(accessibilityLabel(for: starter, index: index))
                .accessibilityHint(isExpanded
                    ? AppLocalized("Fills the message box with this prompt")
                    : AppLocalized("Expands to show all conversation starters"))
                .background { cardHeightReader(index: index) }
                .offset(y: cardOffset(index))
                .scaleEffect(cardScale(index), anchor: .top)
                .zIndex(Double(starters.count - index))
            }
        }
        .frame(height: deckHeight, alignment: .top)
        .contentShape(Rectangle())
        .onTapGesture {
            guard !isExpanded else { return }
            setExpanded(true)
        }
    }

    private func starterCard(_ starter: NovaChatStarter, index: Int) -> some View {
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

            if index == 0 && !isExpanded {
                CodyIconView(.chevronDown, size: 13)
                    .foregroundStyle(CodyColors.iconSecondary)
                    .accessibilityHidden(true)
            }
        }
        // Hiding the content (not the card) keeps every card's height stable
        // while it is still a bare surface in the stack.
        .opacity(isExpanded || index == 0 ? 1 : 0)
        .padding(CodySpacing.lg)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: CodyRadius.section, style: .continuous)
                .fill(CodyColors.bgElevatedPrimary)
                .shadow(color: Color.black.opacity(colorScheme == .dark ? 0.22 : 0.07),
                        radius: 10, y: 4)
        }
        .overlay {
            RoundedRectangle(cornerRadius: CodyRadius.section, style: .continuous)
                .strokeBorder(CodyColors.borderLight, lineWidth: CodySpacing.px)
                .allowsHitTesting(false)
        }
        .contentShape(RoundedRectangle(cornerRadius: CodyRadius.section, style: .continuous))
    }

    private var showLessRow: some View {
        HStack {
            Spacer()
            Button {
                setExpanded(false)
            } label: {
                HStack(spacing: CodySpacing.xs) {
                    CodyIconView(.chevronUp, size: 11)
                    Text(AppLocalized("Show less"))
                        .font(CodyTypography.labelSmall)
                }
                .foregroundStyle(CodyColors.textSecondary)
            }
            .buttonStyle(CodyPressableButtonStyle())
        }
        .padding(.top, CodySpacing.xxs)
    }

    // MARK: - Deck geometry

    private var deckHeight: CGFloat {
        guard !starters.isEmpty else { return 0 }
        if isExpanded {
            let total = starters.indices.reduce(CGFloat.zero) { $0 + cardHeight($1) }
            return total + cardSpacing * CGFloat(starters.count - 1)
        }
        return cardHeight(0) + deckPeek * CGFloat(starters.count - 1)
    }

    private func cardOffset(_ index: Int) -> CGFloat {
        guard isExpanded else { return CGFloat(index) * deckPeek }
        return starters.indices.prefix(index).reduce(CGFloat.zero) { partial, i in
            partial + cardHeight(i) + cardSpacing
        }
    }

    private func cardScale(_ index: Int) -> CGFloat {
        guard !isExpanded else { return 1 }
        return max(0.94, 1 - CGFloat(index) * 0.02)
    }

    private func cardHeight(_ index: Int) -> CGFloat {
        max(cardHeights[index] ?? fallbackCardHeight, 1)
    }

    /// The collapsed stack leaves this much of each card behind the front one
    /// visible.
    private var collapsedDeckHeight: CGFloat {
        cardHeight(0) + deckPeek * CGFloat(max(starters.count - 1, 0))
    }

    private func topInset(availableHeight: CGFloat) -> CGFloat {
        // The header's own height is stable through the expansion, so the
        // inset is too: the greeting stays put and the cards grow downward.
        let header = greetingHeight > 0 ? greetingHeight : 60
        let collapsed = header + CodySpacing.md + collapsedDeckHeight
        return max((availableHeight - collapsed) / 2, 0)
    }

    private func accessibilityLabel(for starter: NovaChatStarter, index: Int) -> Text {
        if isExpanded { return Text(starter.title) }
        return index == 0 ? Text(AppLocalized("Show all suggestions")) : Text(starter.title)
    }

    private var greetingHeightReader: some View {
        GeometryReader { geometry in
            Color.clear.preference(
                key: GreetingHeightKey.self,
                value: geometry.size.height
            )
        }
    }

    private func cardHeightReader(index: Int) -> some View {
        GeometryReader { geometry in
            Color.clear.preference(
                key: StarterCardHeightKey.self,
                value: [index: geometry.size.height]
            )
        }
    }

    // MARK: - State

    private var expansionAnimation: Animation {
        reduceMotion
            ? .easeOut(duration: 0.16)
            : .spring(response: 0.42, dampingFraction: 0.86)
    }

    private func setExpanded(_ expanded: Bool) {
        guard expanded != isExpanded else { return }
        if expanded {
            UIImpactFeedbackGenerator(style: .soft).impactOccurred()
        }
        withAnimation(expansionAnimation) {
            isExpanded = expanded
        }
    }

    private func select(_ starter: NovaChatStarter) {
        withAnimation(expansionAnimation) {
            isExpanded = false
        }
        onSelect(starter.prompt)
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

    private struct NovaChatStarter: Identifiable {
        let id: String
        let title: String
        let subtitle: String
        let symbol: String
        let prompt: String
    }

    private struct GreetingHeightKey: PreferenceKey {
        static var defaultValue: CGFloat = 0

        static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
            value = max(value, nextValue())
        }
    }

    private struct StarterCardHeightKey: PreferenceKey {
        static var defaultValue: [Int: CGFloat] = [:]

        static func reduce(value: inout [Int: CGFloat], nextValue: () -> [Int: CGFloat]) {
            value.merge(nextValue()) { _, new in new }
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
