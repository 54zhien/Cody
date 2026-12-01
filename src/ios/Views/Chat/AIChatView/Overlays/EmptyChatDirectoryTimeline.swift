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
    @State private var expanded = false
    @State private var soul = SoulStore.cachedMetadata
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { viewport in
            ScrollView(.vertical, showsIndicators: false) {
                GreetingDeckLayout(
                    viewportHeight: viewport.size.height,
                    progress: expanded ? 1 : 0,
                    contentKey: deckContentKey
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
                                    .fill(CodyColors.bgElevatedPrimary)
                                    .shadow(color: .black.opacity(0.06), radius: 6, y: 2)
                            }
                            .overlay {
                                RoundedRectangle(cornerRadius: 22, style: .continuous)
                                    .strokeBorder(CodySettingsHairline.strokeColor, lineWidth: CodySpacing.px)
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

    /// Changes only when the deck's text changes, so the layout can reuse its
    /// measured subview sizes for every animation frame instead of re-measuring
    /// text 60 times a second.
    private var deckContentKey: Int {
        var hasher = Hasher()
        hasher.combine(soul.name)
        hasher.combine(starters.count)
        for starter in starters {
            hasher.combine(starter.title)
            hasher.combine(starter.subtitle)
        }
        return hasher.finalize()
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
    var progress: CGFloat
    let contentKey: Int

    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    fileprivate struct Cache {
        var width: CGFloat = -1
        var contentKey: Int = .min
        var sizes: [CGSize] = []
    }

    fileprivate func makeCache(subviews: Subviews) -> Cache { Cache() }

    /// Text measurement is the expensive part of this layout. Measure once per
    /// (width, content) pair and reuse the sizes for every animation frame —
    /// otherwise `sizeThatFits` and `placeSubviews` each re-measure every label
    /// on the way to 120 fps.
    private func measuredSizes(width: CGFloat, subviews: Subviews, cache: inout Cache) -> [CGSize] {
        if cache.width != width || cache.contentKey != contentKey || cache.sizes.count != subviews.count {
            let proposed = ProposedViewSize(width: width, height: nil)
            cache.sizes = subviews.map { $0.sizeThatFits(proposed) }
            cache.width = width
            cache.contentKey = contentKey
        }
        return cache.sizes
    }

    private func frames(width: CGFloat, sizes: [CGSize]) -> [CGRect] {
        guard let header = sizes.first, let footer = sizes.last, sizes.count > 2 else { return [] }
        let cards = sizes.dropFirst().dropLast()
        let height = max(88, cards.map(\.height).max() ?? 0)
        let peek: CGFloat = 4
        let closedHeight = header.height + 20 + height + peek * CGFloat(cards.count - 1)
        let top = max(8, (viewportHeight - closedHeight) / 2)
        var result = [CGRect(x: 0, y: top, width: width, height: header.height)]
        let firstY = top + header.height + 20
        let step = peek + progress * (height + 8 - peek)
        for index in cards.indices {
            let depth = CGFloat(index - cards.startIndex)
            result.append(CGRect(x: 0, y: firstY + depth * step, width: width, height: height))
        }
        let footerY = result[result.count - 1].maxY + 4
        result.append(CGRect(x: 0, y: footerY, width: width, height: footer.height))
        return result
    }

    fileprivate func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout Cache) -> CGSize {
        let width = proposal.width ?? 320
        let boxes = frames(width: width, sizes: measuredSizes(width: width, subviews: subviews, cache: &cache))
        let bottom = boxes.last.map { $0.minY + progress * ($0.height + 8) } ?? 0
        return CGSize(width: width, height: max(viewportHeight, bottom))
    }

    fileprivate func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Cache) {
        let boxes = frames(width: bounds.width,
                           sizes: measuredSizes(width: bounds.width, subviews: subviews, cache: &cache))
        for (view, rect) in zip(subviews, boxes) {
            view.place(at: CGPoint(x: bounds.midX, y: bounds.minY + rect.minY), anchor: .top,
                       proposal: ProposedViewSize(rect.size))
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
