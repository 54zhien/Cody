//
//  SessionLoadingCard.swift
//  Psyche - chat page (AIChatView)
//
//  LoadingDotsView (the three-dot loading indicator used across the session
//  entry path) and SessionLoadingCard (shown while a session's messages load).
//
//  Map of the AIChatView files: AIChatView/AIChatView.swift.
//

import SwiftUI

// MARK: - Session Loading Card

/// Three-dot carousel indicator: dots pulse in a staggered wave. The single
/// loading language for the session-entry path (loading card, in-place reload,
/// kernel boot) — replaces every system ProgressView spinner there, so the
/// old system spinner never appears after / alongside the new loading UI.
struct LoadingDotsView: View {
    var dotSize: CGFloat = 10
    var color: Color = PsycheColors.iconSecondary
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var animating = false

    var body: some View {
        HStack(spacing: dotSize * 0.7) {
            ForEach(0..<3, id: \.self) { i in
                Circle()
                    .fill(color)
                    .frame(width: dotSize, height: dotSize)
                    .scaleEffect(reduceMotion ? 0.85 : (animating ? 1.0 : 0.55))
                    .opacity(reduceMotion ? 0.65 : (animating ? 0.95 : 0.3))
                    .animation(
                        reduceMotion
                            ? nil
                            : .easeInOut(duration: 0.5)
                                .repeatForever(autoreverses: true)
                                .delay(Double(i) * 0.16),
                        value: animating
                    )
            }
        }
        .onAppear {
            if !reduceMotion {
                animating = true
            }
        }
        .accessibilityHidden(true)
    }
}

/// Calm skeleton + shimmering status card shown while ENTERING a session whose
/// messages haven't loaded yet. Respects Reduce Motion via PsycheSkeletonView
/// and PsycheShimmeringText.
struct SessionLoadingCard: View {
    var body: some View {
        VStack(alignment: .leading, spacing: PsycheSpacing.md) {
            HStack(spacing: PsycheSpacing.sm) {
                LoadingDotsView(dotSize: PsycheSpacing.xsPlus, color: PsycheColors.iconSecondary)
                    .frame(height: PsycheSpacing.lg)
                PsycheShimmeringText("Loading…")
                    .font(PsycheTypography.labelLarge)
            }
            VStack(alignment: .leading, spacing: PsycheSpacing.sm) {
                PsycheSkeletonView(height: PsycheSpacing.md, cornerRadius: PsycheRadius.sm)
                PsycheSkeletonView(width: 180, height: PsycheSpacing.md, cornerRadius: PsycheRadius.sm)
            }
        }
        .padding(PsycheSpacing.lg)
        .frame(maxWidth: 260, alignment: .leading)
        .modifier(PsycheSurfaceModifier(radius: PsycheRadius.surface))
        .accessibilityElement(children: .combine)
    }
}
