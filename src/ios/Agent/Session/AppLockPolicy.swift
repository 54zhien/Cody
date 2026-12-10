//
//  AppLockPolicy.swift
//  PsycheApp
//
//  [T-applock-cover-bypass] Pure decision logic for the app-level lock.
//
//  `SessionLockStore.evaluateAppLock()` used to inline this arithmetic, which
//  meant the only way to test "a cancelled Face ID must leave the app locked"
//  was to run the app and cancel the system sheet. The rule is a pure function
//  of the stored preference, the unlock stamp and the time since it was taken,
//  so it lives here — `SessionLockStore` only supplies the inputs and applies
//  the result.
//

import Foundation

enum AppLockPolicy {

    /// [T-applock-repeated-faceid] Grace window for "Lock on exit" mode: only a
    /// background spell of at least this long counts as the user actually
    /// leaving and re-locks the app. Shorter blips keep the existing unlock, so
    /// the user isn't re-prompted for Face ID every time a banner flickers the
    /// scene phase.
    static let lockOnExitGraceSeconds: TimeInterval = 15

    struct Evaluation: Equatable {
        /// Whether the lock screen must be shown.
        var isLocked: Bool
        /// Whether the cached unlock stamp must be dropped as part of this
        /// decision (lock-on-exit only, once the grace window has elapsed).
        var clearUnlockStamp: Bool
    }

    /// - Parameters:
    ///   - appLockEnabled: the user's "Lock App" preference.
    ///   - biometricsAvailable: `BiometricAuth.isAvailable`.
    ///   - unlockStamp: when the app was last unlocked THIS process, if ever.
    ///     `nil` on a cold launch or after the stamp was consumed.
    ///   - idleSeconds: 0 = never auto-lock, < 0 = lock on exit, > 0 = timeout.
    ///   - now: injected for tests.
    ///   - backgroundDuration: seconds spent in background since the unlock
    ///     stamp was taken, or nil when this evaluation follows a foreground
    ///     return that had no recorded background entry.
    static func evaluate(appLockEnabled: Bool,
                         biometricsAvailable: Bool,
                         unlockStamp: Date?,
                         idleSeconds: Int,
                         now: Date,
                         backgroundDuration: TimeInterval?) -> Evaluation {
        // A disabled toggle or a device with no biometrics/passcode can never
        // lock — matches the old guard order.
        guard appLockEnabled, biometricsAvailable else {
            return Evaluation(isLocked: false, clearUnlockStamp: false)
        }
        // Never unlocked this run (cold launch / stamp dropped) → lock.
        guard let stamp = unlockStamp else {
            return Evaluation(isLocked: true, clearUnlockStamp: false)
        }
        if idleSeconds < 0 {
            // "Lock on exit": a genuine background spell re-locks and consumes
            // the stamp. A short inactive↔active blip keeps the unlock.
            if let bg = backgroundDuration, bg >= lockOnExitGraceSeconds {
                return Evaluation(isLocked: true, clearUnlockStamp: true)
            }
            return Evaluation(isLocked: false, clearUnlockStamp: false)
        }
        if idleSeconds == 0 {
            // "Never auto-lock" — once unlocked, stay unlocked this process.
            return Evaluation(isLocked: false, clearUnlockStamp: false)
        }
        return Evaluation(
            isLocked: now.timeIntervalSince(stamp) >= TimeInterval(idleSeconds),
            clearUnlockStamp: false
        )
    }

    /// [T-applock-cover-bypass] A failed or cancelled biometric attempt must
    /// never unlock. Kept as a named rule so the call site cannot drift into
    /// "unlock unless the error is interesting".
    static func unlocksApp(authenticationSucceeded: Bool) -> Bool {
        authenticationSucceeded
    }

    /// [T-applock-toggle-intent] A tap on the "Lock App" switch must ask for
    /// biometrics only when it actually changes the setting. A no-op tap (the
    /// stored value already matches) never prompts.
    static func appLockToggleRequiresAuthentication(desired: Bool, current: Bool) -> Bool {
        desired != current
    }

    /// [T-applock-toggle-intent] The value to persist after the biometric
    /// prompt, or `nil` to leave the setting untouched. A cancelled or failed
    /// prompt never writes — for enabling AND disabling alike, so cancelling
    /// can never flip the switch back on or off behind the user's intent.
    static func appLockValueAfterAuthentication(desired: Bool,
                                                current: Bool,
                                                authenticated: Bool) -> Bool? {
        guard desired != current else { return nil }
        return authenticated ? desired : nil
    }
}
