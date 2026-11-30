//
//  SessionPreviewController.swift
//  Cody
//
//  Custom long-press preview for a sidebar history row. The row's strip grows
//  into a transcript card without the system context menu's blurred lift; the
//  existing SessionContextMenu supplies the liquid options below it.
//

import SwiftUI
import UIKit

@MainActor
final class SessionPreviewController: ObservableObject {
    struct Presentation: Identifiable {
        let id = UUID()
        let session: ChatSession
        let anchor: CGRect
        let actions: SessionMenuActionChannel
    }

    @Published private(set) var presentation: Presentation?

    var isPresented: Bool { presentation != nil }

    func present(session: ChatSession, anchor: CGRect, actions: SessionMenuActionChannel) {
        guard anchor.width > 0, anchor.height > 0 else { return }
        presentation = Presentation(session: session, anchor: anchor, actions: actions)
    }

    func dismiss() {
        presentation = nil
    }
}

struct SessionPreviewOverlay: View {
    @ObservedObject var controller: SessionPreviewController
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var expanded = false
    @State private var excerpts: [SessionMenuExcerpt] = []
    @State private var closing = false

    var body: some View {
        GeometryReader { geo in
            if let presentation = controller.presentation {
                let metrics = Metrics(anchor: presentation.anchor, size: geo.size,
                                      bottomInset: max(20, CodyDisplayGeometry.bottomSafeAreaInset))

                ZStack(alignment: .topLeading) {
                    Color.black.opacity(0.06)
                        .ignoresSafeArea()
                        .contentShape(Rectangle())
                        .onTapGesture { close() }

                    card(presentation, metrics: metrics)
                    menu(presentation, metrics: metrics)
                }
                .ignoresSafeArea()
                .task(id: presentation.id) {
                    expanded = false
                    excerpts = []
                    if !reduceMotion {
                        withAnimation(.spring(response: 0.40, dampingFraction: 0.86)) {
                            expanded = true
                        }
                    } else {
                        expanded = true
                    }
                    // Let the strip finish growing before the (synchronous)
                    // excerpt read touches the main thread.
                    try? await Task.sleep(for: .milliseconds(420))
                    guard !Task.isCancelled else { return }
                    excerpts = ChatStore.shared.loadSessionMenuExcerpt(
                        sessionId: presentation.session.id, deviceId: presentation.session.remoteDeviceId)
                }
            }
        }
        .ignoresSafeArea()
    }

    private struct Metrics {
        let screenWidth: CGFloat
        let cardWidth: CGFloat
        let cardHeight: CGFloat
        let cardTop: CGFloat
        let cardBottom: CGFloat
        let menuTop: CGFloat
        let menuHeight: CGFloat

        init(anchor: CGRect, size: CGSize, bottomInset: CGFloat) {
            let topInset: CGFloat = 59
            let width = min(340, size.width - 32)
            let available = max(360, size.height - topInset - bottomInset - 16)
            let menuHeight = min(340, max(160, available - 220))
            let cardHeight = min(300, max(180, available - menuHeight - 12))
            let bottomLimit = size.height - bottomInset - 8

            // Grow upward from the row's bottom; if the menu would run off the
            // screen, lift the whole card so the menu still fits below it.
            var cardBottom = min(anchor.maxY, bottomLimit - menuHeight - 8)
            cardBottom = max(cardBottom, topInset + 8 + cardHeight)
            let cardTop = cardBottom - cardHeight

            self.screenWidth = size.width
            self.cardWidth = width
            self.cardHeight = cardHeight
            self.cardTop = cardTop
            self.cardBottom = cardBottom
            self.menuTop = cardBottom + 8
            self.menuHeight = menuHeight
        }
    }

    private func card(_ presentation: SessionPreviewController.Presentation, metrics: Metrics) -> some View {
        let corner: CGFloat = expanded ? 26 : 16
        let frame = CGRect(
            x: (metrics.screenWidth - metrics.cardWidth) / 2,
            y: expanded ? metrics.cardTop : presentation.anchor.minY,
            width: metrics.cardWidth,
            height: expanded ? metrics.cardHeight : presentation.anchor.height
        )

        return VStack(alignment: .leading, spacing: 12) {
            Text(verbatim: presentation.session.title ?? AppLocalized("New Chat"))
                .font(CodyTypography.titleSmall)
                .foregroundStyle(CodyColors.textPrimary)
                .lineLimit(1)

            if expanded {
                if excerpts.isEmpty, let fallback = presentation.session.lastMessage, !fallback.isEmpty {
                    excerptText(String(fallback.prefix(1400)), isUser: false, lineLimit: 10)
                } else {
                    ForEach(excerpts.indices, id: \.self) { index in
                        let excerpt = excerpts[index]
                        excerptText(excerpt.text, isUser: excerpt.isUser,
                                    lineLimit: index == excerpts.endIndex - 1 ? 8 : 2)
                    }
                }
            }

            Spacer(minLength: 0)
        }
        .padding(expanded ? 18 : 12)
        .frame(width: frame.width, height: frame.height, alignment: .topLeading)
        .foregroundStyle(CodyColors.textPrimary)
        .background(CodyColors.bgCanvas)
        .clipShape(RoundedRectangle(cornerRadius: corner, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: corner, style: .continuous)
                .strokeBorder(CodySettingsHairline.strokeColor, lineWidth: 1)
                .allowsHitTesting(false)
        }
        .shadow(color: .black.opacity(0.18), radius: 24, y: 10)
        .position(x: frame.midX, y: frame.midY)
        .allowsHitTesting(expanded)
    }

    private func menu(_ presentation: SessionPreviewController.Presentation, metrics: Metrics) -> some View {
        let key = MenuKey(sid: presentation.session.id,
                          pinned: presentation.session.isPinned,
                          title: presentation.session.title,
                          filed: presentation.session.isFiled)

        return ScrollView {
            VStack(spacing: 0) {
                SessionContextMenu(key: key, actions: presentation.actions)
                    .equatable()
            }
            .padding(.vertical, 6)
        }
        .buttonStyle(SessionPreviewMenuButtonStyle())
        .scrollIndicators(.hidden)
        .frame(width: metrics.cardWidth, height: metrics.menuHeight)
        .background {
            SessionPreviewMenuSurface()
        }
        .overlay {
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .strokeBorder(CodySettingsHairline.strokeColor, lineWidth: 1)
                .allowsHitTesting(false)
        }
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .shadow(color: .black.opacity(0.14), radius: 22, y: 8)
        .position(x: metrics.screenWidth / 2, y: metrics.menuTop + metrics.menuHeight / 2)
        .opacity(expanded ? 1 : 0)
        .scaleEffect(expanded ? 1 : 0.97, anchor: .top)
        .allowsHitTesting(expanded)
    }

    private func excerptText(_ text: String, isUser: Bool, lineLimit: Int) -> some View {
        let options = AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        let content = (try? AttributedString(markdown: text, options: options)) ?? AttributedString(text)
        return Text(content)
            .font(CodyTypography.bodyMedium)
            .foregroundStyle(isUser ? CodyColors.textSecondary : CodyColors.textPrimary)
            .lineLimit(lineLimit)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, isUser ? 10 : 0)
            .padding(.vertical, isUser ? 8 : 0)
            .background(isUser ? CodyColors.bgSecondary : .clear, in: RoundedRectangle(cornerRadius: 12))
    }

    private func close() {
        guard !closing else { return }
        closing = true
        withAnimation(.easeOut(duration: 0.16)) { expanded = false }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(170))
            controller.dismiss()
            closing = false
        }
    }
}

private struct SessionPreviewMenuButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(CodyTypography.bodyMedium)
            .foregroundStyle(CodyColors.textPrimary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 16)
            .padding(.vertical, 11)
            .background(configuration.isPressed ? CodyColors.bgSecondary : .clear)
            .contentShape(Rectangle())
    }
}

private struct SessionPreviewMenuSurface: View {
    var body: some View {
        if #available(iOS 26.0, *), !MacOS27GlassWorkaround.isActive {
            Color.clear
                .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        } else {
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(.regularMaterial)
        }
    }
}
