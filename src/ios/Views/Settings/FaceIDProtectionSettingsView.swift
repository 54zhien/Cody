//
//  FaceIDProtectionSettingsView.swift
//  CodyApp
//
//  Settings entry for per-session biometric protection. Surfaces the
//  master toggle, an idle-timeout picker, and (when relevant) a count of
//  currently-locked sessions with a "clear all" affordance.
//
//  Hidden in the parent settings list when the device lacks biometric
//  capability — see `BiometricAuth.isAvailable`.
//

import SwiftUI

struct FaceIDProtectionSettingsView: View {
    @ObservedObject private var store = SessionLockStore.shared
    @AppStorage(SessionLockDefaultsKey.enabled) private var enabled: Bool = false
    @AppStorage(SessionLockDefaultsKey.idleSeconds) private var idleSeconds: Int = 300
    @AppStorage(SessionLockDefaultsKey.appLockEnabled) private var appLockEnabled: Bool = false
    @AppStorage(SessionLockDefaultsKey.appLockIdleSeconds) private var appLockIdleSeconds: Int = -1
    /// [T-applock-cover-bypass] Set while this view itself rewrites the toggle
    /// (optimistic revert / rollback) so the onChange handler does not treat
    /// its own write as a new user gesture and prompt again.
    @State private var adjustingAppLockToggle = false

    var body: some View {
        CodySettingsScrollPage {
            // MARK: - App Lock
            CodySettingsNovaSection(footer: "When enabled, \(BiometricAuth.biometryDisplayName) (or device passcode) is required every time you open the app.") {
                Toggle(isOn: $appLockEnabled) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Lock App")
                        Text("Require \(BiometricAuth.biometryDisplayName) to cody.")
                            .font(CodyTypography.bodySmall)
                            .foregroundStyle(CodyColors.textSecondary)
                    }
                }
                .tint(.green)
                .onChange(of: appLockEnabled) { newValue in
                    guard !adjustingAppLockToggle else { return }
                    // [T-applock-cover-bypass] Turning the lock ON and OFF both
                    // require a successful biometric check. Disabling used to
                    // write the preference straight through, so anyone holding
                    // an unlocked-but-now-locked phone could simply switch the
                    // lock off without authenticating.
                    if !newValue {
                        // @AppStorage already persisted `false`; put it back
                        // while the prompt is up so a cancel leaves the lock
                        // enabled and the switch shows the truth.
                        setAppLockToggle(true)
                    }
                    Task { @MainActor in
                        let reason = newValue
                            ? AppLocalized("Enable \(BiometricAuth.biometryDisplayName) app lock")
                            : AppLocalized("Turn off \(BiometricAuth.biometryDisplayName) app lock")
                        let ok = await BiometricAuth.authenticate(reason: reason)
                        guard ok else {
                            // Enabling failed/cancelled — reflect it. The
                            // disable path already reverted optimistically.
                            if newValue { setAppLockToggle(false) }
                            return
                        }
                        if newValue {
                            store.appLockEnabled = true
                            store.noteAppUnlock()
                        } else {
                            // Suppress the onChange this write would raise.
                            adjustingAppLockToggle = true
                            store.appLockEnabled = false
                            appLockEnabled = false
                            DispatchQueue.main.async { adjustingAppLockToggle = false }
                            store.clearAppUnlock()
                        }
                    }
                }
                .settingsNovaControlRow()
            }

            if appLockEnabled {
                CodySettingsNovaSection("App Lock Timeout", footer: "How long after leaving the app before the lock re-engages.") {
                    HStack {
                        Text(AppLocalized("Require unlock"))
                            .foregroundStyle(CodyColors.textPrimary)
                        Spacer(minLength: CodySpacing.sm)
                        Picker(AppLocalized("Require unlock"), selection: $appLockIdleSeconds) {
                            ForEach(SessionLockIdleOption.allOptions) { opt in
                                Text(opt.labelKey).tag(opt.seconds)
                            }
                        }
                        .labelsHidden()
                        .pickerStyle(.menu)
                        .tint(CodyColors.textSecondary)
                        .onChange(of: appLockIdleSeconds) { newValue in
                            store.appLockIdleSeconds = newValue
                        }
                    }
                    .settingsNovaControlRow()
                }
            }

            // MARK: - Per-Session Lock
            CodySettingsNovaSection(footer: "When enabled, locked sessions require \(BiometricAuth.biometryDisplayName) (or device passcode) before their contents are revealed.") {
                Toggle(isOn: $enabled) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Lock Sessions")
                        Text("Long-press a session in the list to lock it.")
                            .font(CodyTypography.bodySmall)
                            .foregroundStyle(CodyColors.textSecondary)
                    }
                }
                .tint(.green)
                .onChange(of: enabled) { newValue in
                    guard newValue else { return }
                    Task { @MainActor in
                        let reason = AppLocalized("Enable \(BiometricAuth.biometryDisplayName) protection for chat sessions")
                        let ok = await BiometricAuth.authenticate(reason: reason)
                        if !ok {
                            enabled = false
                        }
                    }
                }
                .settingsNovaControlRow()
            }

            if enabled {
                CodySettingsNovaSection("Session Lock Timeout", footer: "After leaving an unlocked session, the lock re-engages once the idle window elapses.") {
                    HStack {
                        Text(AppLocalized("Re-lock after idle"))
                            .foregroundStyle(CodyColors.textPrimary)
                        Spacer(minLength: CodySpacing.sm)
                        Picker(AppLocalized("Re-lock after idle"), selection: $idleSeconds) {
                            ForEach(SessionLockIdleOption.allOptions) { opt in
                                Text(opt.labelKey).tag(opt.seconds)
                            }
                        }
                        .labelsHidden()
                        .pickerStyle(.menu)
                        .tint(CodyColors.textSecondary)
                    }
                    .settingsNovaControlRow()
                }

                CodySettingsNovaSection {
                    HStack {
                        Text("Locked sessions")
                        Spacer()
                        Text("\(store.lockedSessionIds.count)")
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }
                    .settingsNovaControlRow()
                    if !store.lockedSessionIds.isEmpty {
                        CodySettingsNovaDivider(leadingInset: 18)
                        CodySettingsNovaActionRow("Remove All Locks", systemImage: nil, isDestructive: true) {
                            Task { @MainActor in
                                let reason = AppLocalized("Remove all session locks")
                                let ok = await BiometricAuth.authenticate(reason: reason)
                                if ok {
                                    for sid in store.lockedSessionIds {
                                        store.unlockPermanently(sid)
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle("\(BiometricAuth.biometryDisplayName) Protection")
        .navigationBarTitleDisplayMode(.inline)
    }

    /// Write the toggle without re-entering the `onChange` handler. The flag is
    /// cleared on the next runloop hop because `@AppStorage` re-publishes from
    /// a UserDefaults change notification, which can land after this call.
    private func setAppLockToggle(_ value: Bool) {
        adjustingAppLockToggle = true
        appLockEnabled = value
        DispatchQueue.main.async { adjustingAppLockToggle = false }
    }
}
