//
//  BotSegmentsSheet.swift
//  Psyche - home screen (session list, navigation, settings entry)
//
//  History of a Bot's continuous conversation segments (Part 1, Part 2, …).
//  The active segment is the one new messages land in; every older segment
//  is archived but still openable. "New Part" starts the next segment.
//

import SwiftUI

struct BotSegmentsSheet: View {
    let bot: BotProfile
    let onOpenSegment: (ChatSession) -> Void
    let onStartNewPart: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var segments: [ChatSession] = []
    @State private var hasLoaded = false

    var body: some View {
        NavigationStack {
            List {
                if !hasLoaded {
                    HStack {
                        Spacer(minLength: 0)
                        ProgressView()
                        Spacer(minLength: 0)
                    }
                    .listRowSeparator(.hidden)
                } else if segments.isEmpty {
                    Text("No conversation parts yet")
                        .foregroundStyle(PsycheColors.textSecondary)
                        .listRowSeparator(.hidden)
                } else {
                    ForEach(segments) { segment in
                        segmentRow(segment)
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle(bot.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("New Part") {
                        onStartNewPart()
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
            .task {
                segments = await BotStore.shared.listSegments(for: bot.id)
                hasLoaded = true
            }
        }
    }

    private func segmentRow(_ segment: ChatSession) -> some View {
        let isActive = !segment.isArchivedBotSegment
        return Button {
            onOpenSegment(segment)
            dismiss()
        } label: {
            HStack(alignment: .top, spacing: PsycheSpacing.smPlus) {
                VStack(alignment: .leading, spacing: PsycheSpacing.xxs) {
                    HStack(spacing: PsycheSpacing.xsPlus) {
                        Text(verbatim: "Part \(segment.effectiveSegmentIndex)")
                            .font(PsycheTypography.labelLarge)
                            .foregroundStyle(PsycheColors.textPrimary)

                        Text(isActive ? "Active" : "Archived")
                            .font(.system(size: 9.5, weight: .semibold))
                            .foregroundStyle(isActive ? PsycheColors.statusSuccessText : PsycheColors.textTertiary)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(
                                Capsule().fill(
                                    isActive
                                        ? PsycheColors.statusSuccessText.opacity(0.13)
                                        : PsycheColors.bgTertiary
                                )
                            )
                    }

                    Text(verbatim: segment.lastMessage ?? "No messages yet")
                        .font(.system(size: 13))
                        .foregroundStyle(PsycheColors.textSecondary)
                        .lineLimit(2)
                }

                Spacer(minLength: 0)

                Text(verbatim: SessionRow.relativeDateImpl(segment.updatedAt))
                    .font(.system(size: 11.5))
                    .foregroundStyle(PsycheColors.textTertiary)
                    .lineLimit(1)
            }
            .padding(.vertical, 3)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "Part \(segment.effectiveSegmentIndex)"))
        .accessibilityValue(Text(verbatim: isActive ? "Active" : "Archived"))
    }
}
