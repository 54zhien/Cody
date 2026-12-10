//
//  SessionPreviewController.swift
//  Psyche
//
//  Presents the compact sidebar history menu at the pressed row.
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
    @State private var closing = false

    var body: some View {
        GeometryReader { geo in
            if let presentation = controller.presentation {
                let metrics = Metrics(anchor: presentation.anchor, size: geo.size,
                                      bottomInset: max(20, PsycheDisplayGeometry.bottomSafeAreaInset))

                ZStack(alignment: .topLeading) {
                    Color.black.opacity(0.06)
                        .ignoresSafeArea()
                        .contentShape(Rectangle())
                        .onTapGesture { close() }

                    menu(presentation, metrics: metrics)
                }
                .ignoresSafeArea()
                .task(id: presentation.id) {
                    expanded = false
                    if !reduceMotion {
                        withAnimation(.spring(response: 0.40, dampingFraction: 0.86)) {
                            expanded = true
                        }
                    } else {
                        expanded = true
                    }
                }
            }
        }
        .ignoresSafeArea()
    }

    private struct Metrics {
        let screenWidth: CGFloat
        let menuWidth: CGFloat
        let menuTop: CGFloat
        let menuHeight: CGFloat

        init(anchor: CGRect, size: CGSize, bottomInset: CGFloat) {
            let topInset: CGFloat = 59
            let bottomLimit = size.height - bottomInset - 8
            let available = max(0, bottomLimit - topInset)
            let menuHeight = min(available, min(340, max(160, available - 228)))
            let belowRow = anchor.maxY + 8
            let aboveRow = anchor.minY - 8 - menuHeight
            let proposedTop = belowRow + menuHeight <= bottomLimit ? belowRow : aboveRow

            self.screenWidth = size.width
            self.menuWidth = max(0, min(340, size.width - 32))
            self.menuTop = max(topInset, min(proposedTop, bottomLimit - menuHeight))
            self.menuHeight = menuHeight
        }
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
        .frame(width: metrics.menuWidth, height: metrics.menuHeight)
        .background {
            SessionPreviewMenuSurface()
        }
        .overlay {
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .strokeBorder(PsycheSettingsHairline.strokeColor, lineWidth: 1)
                .allowsHitTesting(false)
        }
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .shadow(color: .black.opacity(0.14), radius: 22, y: 8)
        .position(x: metrics.screenWidth / 2, y: metrics.menuTop + metrics.menuHeight / 2)
        .opacity(expanded ? 1 : 0)
        .scaleEffect(expanded ? 1 : 0.97, anchor: .top)
        .allowsHitTesting(expanded)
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
            .font(PsycheTypography.bodyMedium)
            .foregroundStyle(PsycheColors.textPrimary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 16)
            .padding(.vertical, 11)
            .background(configuration.isPressed ? PsycheColors.bgSecondary : .clear)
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
