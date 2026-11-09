import SwiftUI
import LocalAuthentication
import Observation

@Observable
public final class AppState {
    public var currentLanguage: AppLanguage = .en
    public var isLowBudgetModeActive: Bool = false
    public var isBiometricsLocked: Bool = false
    public var isBiometricsEnabled: Bool = false
    public var hasCompletedOnboarding: Bool = false
    public var authErrorMessage: String? = nil

    public init() {}

    public func authenticateWithBiometrics() async -> Bool {
        guard isBiometricsEnabled else {
            isBiometricsLocked = false
            return true
        }

        let context = LAContext()
        var error: NSError?

        if context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) {
            let reason = "Unlock Hishab to access your personal student finances."
            do {
                let success = try await context.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, localizedReason: reason)
                await MainActor.run {
                    self.isBiometricsLocked = !success
                }
                return success
            } catch {
                await MainActor.run {
                    self.authErrorMessage = error.localizedDescription
                    self.isBiometricsLocked = true
                }
                return false
            }
        } else {
            // Biometrics unavailable or not enrolled
            await MainActor.run {
                self.isBiometricsLocked = false
            }
            return true
        }
    }
}

