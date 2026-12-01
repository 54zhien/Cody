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
    @Environment(\.displayScale) private var displayScale
    @State private var expanded = false
    @State private var soul = SoulStore.cachedMetadata
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { viewport in
            ScrollView(.vertical, showsIndicators: false) {
                GreetingDeckLayout(
                    viewportHeight: viewport.size.height,
                    expanded: expanded
                ) {
                    VStack(spacing: 4) {
                        Text(AppLocalized("Welcome to Cody 👋"))
                            .font(.title3.weight(.medium))
                            .accessibilityAddTraits(.isHeader)
                        if !soul.name.isEmpty && soul.name != SoulMetadata.default.name {
                            Text(soul.name).font(.caption)
                        }
                        Text(AppLocalized("Choose a starting point, or write your own message."))
                            .font(.body)
                            .foregroundStyle(CodyColors.textSecondary)
                    }
                    .multilineTextAlignment(.center)
                    .foregroundStyle(CodyColors.textPrimary)

                    ForEach(Array(starters.enumerated()), id: \.element.id) { index, starter in
                        Button {
                            if expanded {
                                toggleDeck()
                                onSelect(starter.prompt)
                            } else {
                                toggleDeck()
                            }
                        } label: {
                            HStack(spacing: 12) {
                                Text(verbatim: starter.glyph)
                                    .font(.title)
                                    .accessibilityHidden(true)
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(starter.title).font(.body.weight(.medium))
                                    Text(starter.subtitle)
                                        .font(.subheadline)
                                        .foregroundStyle(CodyColors.textSecondary)
                                }
                                .lineLimit(2)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            .foregroundStyle(CodyColors.textPrimary)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 12)
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                            .background {
                                RoundedRectangle(cornerRadius: 22, style: .continuous)
                                    .fill(CodySettingsHairline.cardFill)
                                    .shadow(color: index == 0 ? .black.opacity(0.06) : .clear, radius: 6, y: 2)
                            }
                            .overlay {
                                RoundedRectangle(cornerRadius: 22, style: .continuous)
                                    .strokeBorder(Color.primary.opacity(0.26), lineWidth: 1 / displayScale)
                            }
                        }
                        .buttonStyle(.plain)
                        .scaleEffect(x: expanded ? 1 : 1 - CGFloat(index) * 0.036, y: 1)
                        .zIndex(Double(4 - index))
                        .allowsHitTesting(expanded || index == 0)
                        .accessibilityHidden(!expanded && index != 0)
                        .accessibilityLabel(Text(expanded ? starter.title : AppLocalized("Show all suggestions")))
                        .accessibilityHint(Text(expanded ? AppLocalized("Fills the message box with this prompt") : AppLocalized("Expands to show all conversation starters")))
                    }

                    Button(action: toggleDeck) {
                        Label(AppLocalized("Show less"), image: "cody_chevron_up")
                            .font(.footnote)
                            .frame(minHeight: 44)
                    }
                    .foregroundStyle(CodyColors.textSecondary)
                    .opacity(expanded ? 1 : 0)
                    .allowsHitTesting(expanded)
                    .accessibilityHidden(!expanded)
                }
                .frame(maxWidth: 420)
                .padding(.horizontal, 4)
                .frame(maxWidth: .infinity)
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .soulMdChanged)) { _ in
            soul = SoulStore.cachedMetadata
        }
    }

    private func toggleDeck() {
        withAnimation(reduceMotion ? nil : .spring(response: 0.38, dampingFraction: 1.0)) {
            expanded.toggle()
        }
    }

    private var starters: [NovaChatStarter] {
        [
            NovaChatStarter(
                id: "explain",
                title: AppLocalized("Explain"),
                subtitle: AppLocalized("Make a complex topic easier to understand."),
                glyph: "💡",
                prompt: AppLocalized("Explain a topic in simple terms.")
            ),
            NovaChatStarter(
                id: "write",
                title: AppLocalized("Write & create"),
                subtitle: AppLocalized("Draft, revise, or brainstorm something new."),
                glyph: "✍️",
                prompt: AppLocalized("Help me draft or brainstorm an idea.")
            ),
            NovaChatStarter(
                id: "code",
                title: AppLocalized("Code & debug"),
                subtitle: AppLocalized("Find the cause and work toward a fix."),
                glyph: "💻",
                prompt: AppLocalized("Help me debug this code. Explain the cause and suggest a fix.")
            ),
            NovaChatStarter(
                id: "plan",
                title: AppLocalized("Plan & organize"),
                subtitle: AppLocalized("Break an idea into clear, practical next steps."),
                glyph: "🗓️",
                prompt: AppLocalized("Help me make a clear, practical plan.")
            ),
        ]
    }

    private struct NovaChatStarter: Identifiable {
        let id: String
        let title: String
        let subtitle: String
        let glyph: String
        let prompt: String
    }

}

/// The header and front card share the same anchor throughout the expansion.
/// Each remaining card interpolates between its exposed edge and its own row.
private struct GreetingDeckLayout: Layout {
    let viewportHeight: CGFloat
    let expanded: Bool

    struct Measurements {
        var width: CGFloat = -1
        var header: CGFloat = 0
        var card: CGFloat = 96
        var footer: CGFloat = 0
    }

    func makeCache(subviews: Subviews) -> Measurements { Measurements() }

    func updateCache(_ cache: inout Measurements, subviews: Subviews) {
        cache = Measurements()
    }

    private func measure(_ width: CGFloat, subviews: Subviews, cache: inout Measurements) {
        guard width != cache.width else { return }
        let proposal = ProposedViewSize(width: width, height: nil)
        cache.width = width
        cache.header = subviews[0].sizeThatFits(proposal).height
        cache.card = max(96, subviews.dropFirst().dropLast().map { $0.sizeThatFits(proposal).height }.max() ?? 0)
        cache.footer = subviews[subviews.count - 1].sizeThatFits(proposal).height
    }

    private func headerY(_ measurements: Measurements, cardCount: Int) -> CGFloat {
        let collapsed = measurements.header + 20 + measurements.card + CGFloat(cardCount - 1) * 4
        return max(8, (viewportHeight - collapsed) / 2)
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout Measurements) -> CGSize {
        let width = proposal.width ?? 320
        measure(width, subviews: subviews, cache: &cache)
        let count = subviews.count - 2
        let firstY = headerY(cache, cardCount: count) + cache.header + 20
        let contentHeight = firstY + cache.card + CGFloat(count - 1) * (expanded ? cache.card + 8 : 4)
        return CGSize(width: width, height: max(viewportHeight, contentHeight + (expanded ? cache.footer + 12 : 0)))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Measurements) {
        measure(bounds.width, subviews: subviews, cache: &cache)
        let count = subviews.count - 2
        let header = bounds.minY + headerY(cache, cardCount: count)
        let first = header + cache.header + 20
        let step = expanded ? cache.card + 8 : 4
        func place(_ index: Int, at y: CGFloat, height: CGFloat) {
            subviews[index].place(at: CGPoint(x: bounds.midX, y: y), anchor: .top,
                                  proposal: ProposedViewSize(width: bounds.width, height: height))
        }
        place(0, at: header, height: cache.header)
        for index in 0..<count {
            place(index + 1, at: first + CGFloat(index) * step, height: cache.card)
        }
        place(count + 1, at: first + CGFloat(count - 1) * step + cache.card + 4, height: cache.footer)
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
