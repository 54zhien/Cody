import SwiftUI

struct AppLockOverlay: View {
    @ObservedObject private var store = SessionLockStore.shared
    @State private var isAuthenticating = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .title2) private var iconSize = CodySpacing.s48

    var body: some View {
        if store.appIsLocked {
            ZStack {
                CodyColors.bgCanvas
                    .ignoresSafeArea()

                GeometryReader { geometry in
                    ScrollView {
                        CodySettingsNovaSection {
                            VStack(spacing: CodySpacing.xxl) {
                                Image(systemName: BiometricAuth.biometryIconName)
                                    .font(.system(size: iconSize, weight: .regular))
                                    .foregroundStyle(CodyColors.iconPrimary)
                                    .accessibilityHidden(true)

                                Text("Cody is Locked")
                                    .font(CodyTypography.headlineSmall)
                                    .foregroundStyle(CodyColors.textPrimary)
                                    .accessibilityAddTraits(.isHeader)

                                Text("Tap to unlock with \(BiometricAuth.biometryDisplayName)")
                                    .font(CodyTypography.bodyMedium)
                                    .foregroundStyle(CodyColors.textSecondary)

                                Button {
                                    authenticate()
                                } label: {
                                    Text("Unlock")
                                        .font(CodyTypography.titleMedium)
                                        .padding(.horizontal, CodySpacing.lg)
                                }
                                .buttonStyle(CodyPrimaryCapsuleButtonStyle())
                                .disabled(isAuthenticating)
                            }
                            .padding(CodySpacing.xxl)
                            .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: 420)
                        .padding(.horizontal, CodySpacing.lg)
                        .padding(.vertical, CodySpacing.xxl)
                        .frame(maxWidth: .infinity, minHeight: geometry.size.height)
                    }
                }
            }
            .transition(reduceMotion ? .identity : .opacity)
            .onAppear {
                authenticate()
            }
        } else if store.showPrivacyScreen {
            CodyColors.bgCanvas
                .ignoresSafeArea()
        }
    }

    private func authenticate() {
        guard !isAuthenticating else { return }
        isAuthenticating = true
        Task { @MainActor in
            let reason = AppLocalized("Unlock Cody")
            let ok = await BiometricAuth.authenticate(reason: reason)
            // [T-applock-cover-bypass] Cancelling or failing the system sheet
            // must leave `appIsLocked` true. `completeAppUnlockAttempt` is the
            // single place that enforces that — the failure path deliberately
            // does nothing at all.
            if ok {
                withAnimation(CodyMotion.resolved(CodyMotion.house, reduceMotion: reduceMotion)) {
                    store.completeAppUnlockAttempt(success: true)
                }
            }
            isAuthenticating = false
        }
    }
}
