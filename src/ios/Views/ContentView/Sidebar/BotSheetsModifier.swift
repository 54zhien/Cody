//
//  BotSheetsModifier.swift
//  Psyche - home screen (session list, navigation, settings entry)
//
//  Every Bot-related presentation (editor sheet, segment history, delete
//  confirmation) plus the `/new-part` navigation notification, kept out of
//  ContentView.body so its type-checker budget is undisturbed — same pattern
//  as FolderAlertsModifier.
//

import SwiftUI

extension Notification.Name {
    /// Posted after `/new-part` creates a fresh Bot segment. `userInfo`:
    /// `["sessionId": <new ChatSession id>]`. ContentView listens here so the
    /// swap happens on iPhone and iPad alike.
    static let openBotSegmentSession = Notification.Name("PsycheOpenBotSegmentSession")
}

struct BotSheetsModifier: ViewModifier {
    @Binding var isPresentingBotEditor: Bool
    @Binding var editingBot: BotProfile?
    @Binding var segmentsSheetBot: BotProfile?
    @Binding var deletingBot: BotProfile?
    let onOpenSession: (String) -> Void
    var onSessionsChanged: () -> Void = {}

    private var deleteTitle: String {
        guard let bot = deletingBot else { return AppLocalized("Delete Bot?") }
        return AppLocalized("Delete \(bot.name)?")
    }

    func body(content: Content) -> some View {
        content
            .sheet(isPresented: $isPresentingBotEditor, onDismiss: {
                editingBot = nil
            }) {
                BotEditorSheet(existingBot: editingBot) { _ in
                    editingBot = nil
                }
            }
            .sheet(item: $segmentsSheetBot) { bot in
                BotSegmentsSheet(
                    bot: bot,
                    onOpenSegment: { segment in
                        segmentsSheetBot = nil
                        onOpenSession(segment.id)
                    },
                    onStartNewPart: {
                        segmentsSheetBot = nil
                        Task { @MainActor in
                            guard let session = await BotStore.shared.startNewSegment(for: bot.id) else {
                                return
                            }
                            onSessionsChanged()
                            onOpenSession(session.id)
                        }
                    }
                )
            }
            .confirmationDialog(
                deleteTitle,
                isPresented: Binding(
                    get: { deletingBot != nil },
                    set: { if !$0 { deletingBot = nil } }
                ),
                titleVisibility: .visible,
                presenting: deletingBot
            ) { bot in
                Button("Delete Bot and Chats", role: .destructive) {
                    delete(bot, deleteSessions: true)
                }
                Button("Remove Bot Only") {
                    delete(bot, deleteSessions: false)
                }
                Button("Cancel", role: .cancel) { deletingBot = nil }
            } message: { bot in
                Text("Deleting \(bot.name) also deletes its conversation parts. Removing it keeps those sessions in Chats.")
            }
            .onReceive(NotificationCenter.default.publisher(for: .openBotSegmentSession)) { note in
                guard let sessionId = note.userInfo?["sessionId"] as? String else { return }
                onOpenSession(sessionId)
            }
    }

    private func delete(_ bot: BotProfile, deleteSessions: Bool) {
        deletingBot = nil
        Task { @MainActor in
            await BotStore.shared.deleteBot(id: bot.id, deleteSessions: deleteSessions)
            onSessionsChanged()
        }
    }
}

extension ContentView {
    /// One-line presentation hook for `ContentView.body`.
    var botSheetsModifier: BotSheetsModifier {
        BotSheetsModifier(
            isPresentingBotEditor: $showBotEditor,
            editingBot: $editingBot,
            segmentsSheetBot: $segmentsSheetBot,
            deletingBot: $deletingBot,
            onOpenSession: { sessionId in
                switchToSession(sessionId, animated: false)
                closeNovaDrawer()
                refreshSessionList()
            },
            onSessionsChanged: {
                refreshSessionList()
            }
        )
    }
}
