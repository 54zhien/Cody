//
//  DeleteConfirmSheet.swift
//  Psyche - home screen (session list, navigation, settings entry)
//
//  Confirmation sheet for deleting sessions, listing what will be removed
//  (DeleteInfo from ContentView+SessionActions).
//
//  Map of the ContentView files: ContentView/ContentView.swift.
//

import SwiftUI

// MARK: - Delete Confirm Sheet

struct DeleteConfirmSheet: View {
    @Binding var info: ContentView.DeleteInfo?
    let isLoading: Bool
    let onDelete: () -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        let cardShape = RoundedRectangle(cornerRadius: PsycheRadius.surface, style: .continuous)
        NavigationStack {
            VStack(spacing: 0) {
                if isLoading || info == nil {
                    VStack(spacing: PsycheSpacing.lg) {
                        Spacer()
                        VStack(alignment: .leading, spacing: PsycheSpacing.md) {
                            PsycheShimmeringText("Calculating…")
                                .font(PsycheTypography.titleSmall)
                            PsycheSkeletonView(height: PsycheSpacing.lg, cornerRadius: PsycheRadius.sm)
                            PsycheSkeletonView(width: 180, height: PsycheSpacing.lg, cornerRadius: PsycheRadius.sm)
                        }
                        .padding(PsycheSpacing.lg)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(cardShape.fill(PsycheColors.bgGroupedSurface))
                        .overlay {
                            cardShape.strokeBorder(PsycheColors.borderLight, lineWidth: PsycheSpacing.px)
                                .allowsHitTesting(false)
                        }
                        Spacer()
                    }
                    .padding(PsycheSpacing.lg)
                    let _ = print("[DELETE] DeleteConfirmSheet showing ProgressView. isLoading=\(isLoading), info is \(info == nil ? "nil" : "non-nil")")
                } else if let info {
                    let _ = print("[DELETE] DeleteConfirmSheet showing info. sessionCount=\(info.sessionCount)")
                    ScrollView {
                        VStack(alignment: .leading, spacing: 0) {
                            // Sessions
                            infoRow(
                                title: "Sessions",
                                value: info.childCount > 0
                                    ? "\(info.sessionCount - info.childCount) session\(info.sessionCount - info.childCount == 1 ? "" : "s") + \(info.childCount) agent session\(info.childCount == 1 ? "" : "s") and all messages"
                                    : "\(info.sessionCount) session\(info.sessionCount == 1 ? "" : "s") and all messages"
                            )
                            .padding(PsycheSpacing.lg)

                            // Files
                            if info.totalFileCount > 0 {
                                PsycheColors.separator.frame(height: PsycheSpacing.px)
                                VStack(alignment: .leading, spacing: PsycheSpacing.xsPlus) {
                                    Text("Associated Files")
                                        .font(PsycheTypography.labelLarge)
                                        .foregroundStyle(PsycheColors.textPrimary)
                                    ForEach(info.fileNames, id: \.self) { name in
                                        HStack(spacing: PsycheSpacing.xsPlus) {
                                            PsycheIconView(systemName: "doc")
                                                .font(PsycheTypography.bodySmall)
                                                .foregroundStyle(PsycheColors.iconSecondary)
                                                .accessibilityHidden(true)
                                            Text(name)
                                                .font(PsycheTypography.bodyMedium)
                                                .foregroundStyle(PsycheColors.textSecondary)
                                        }
                                    }
                                    if info.totalFileCount > info.fileNames.count {
                                        Text("and \(info.totalFileCount - info.fileNames.count) more file\(info.totalFileCount - info.fileNames.count == 1 ? "" : "s")")
                                            .font(PsycheTypography.bodySmall)
                                            .foregroundStyle(PsycheColors.textTertiary)
                                    }
                                }
                                .padding(PsycheSpacing.lg)
                            }

                            PsycheColors.separator.frame(height: PsycheSpacing.px)

                            // Storage
                            infoRow(title: "Releases Storage", value: info.formattedSize, monospacedDigits: true)
                                .padding(PsycheSpacing.lg)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(cardShape.fill(PsycheColors.bgGroupedSurface))
                        .overlay {
                            cardShape.strokeBorder(PsycheColors.borderLight, lineWidth: PsycheSpacing.px)
                                .allowsHitTesting(false)
                        }
                        .padding(PsycheSpacing.lg)
                    }

                    // Buttons
                    VStack(spacing: PsycheSpacing.smPlus) {
                        Button(role: .destructive) {
                            onDelete()
                            dismiss()
                        } label: {
                            Text("Delete (\(info.formattedSize))")
                                .font(PsycheTypography.titleMedium)
                                .monospacedDigit()
                                .foregroundStyle(PsycheColors.statusErrorText)
                                .frame(maxWidth: .infinity, minHeight: PsycheControlHeight.standard)
                                .padding(.horizontal, PsycheSpacing.lg)
                                .background(
                                    RoundedRectangle(cornerRadius: PsycheRadius.pill, style: .continuous)
                                        .fill(PsycheColors.statusErrorBg)
                                )
                                .overlay {
                                    RoundedRectangle(cornerRadius: PsycheRadius.pill, style: .continuous)
                                        .strokeBorder(PsycheColors.statusErrorText.opacity(0.25), lineWidth: PsycheSpacing.px)
                                        .allowsHitTesting(false)
                                }
                                .contentShape(Capsule())
                        }
                        .buttonStyle(PsychePressableButtonStyle())

                        Button {
                            dismiss()
                        } label: {
                            Text("Cancel")
                                .font(PsycheTypography.titleSmall)
                                .foregroundStyle(PsycheColors.textPrimary)
                                .frame(maxWidth: .infinity, minHeight: PsycheControlHeight.standard)
                                .padding(.horizontal, PsycheSpacing.lg)
                                .background(
                                    RoundedRectangle(cornerRadius: PsycheRadius.pill, style: .continuous)
                                        .fill(PsycheColors.interactiveSecondaryBg)
                                )
                                .overlay {
                                    RoundedRectangle(cornerRadius: PsycheRadius.pill, style: .continuous)
                                        .strokeBorder(PsycheColors.borderLight, lineWidth: PsycheSpacing.px)
                                        .allowsHitTesting(false)
                                }
                                .contentShape(Capsule())
                        }
                        .buttonStyle(PsychePressableButtonStyle())
                    }
                    .padding(.horizontal, PsycheSpacing.xl)
                    .padding(.vertical, PsycheSpacing.md)
                    .background {
                        if reduceTransparency {
                            PsycheColors.bgGroupedSurface
                        } else {
                            Rectangle().fill(.bar)
                        }
                    }
                    .overlay(alignment: .top) {
                        PsycheColors.separator.frame(height: PsycheSpacing.px)
                    }
                }
            }
            .background(PsycheColors.bgGrouped)
            .navigationTitle("Confirm Deletion")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private func infoRow(title: LocalizedStringKey, value: String, monospacedDigits: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: PsycheSpacing.xs) {
            Text(title)
                .font(PsycheTypography.labelLarge)
                .foregroundStyle(PsycheColors.textPrimary)
            Group {
                if monospacedDigits {
                    Text(value).monospacedDigit()
                } else {
                    Text(value)
                }
            }
            .font(PsycheTypography.bodyMedium)
            .foregroundStyle(PsycheColors.textSecondary)
        }
    }
}
