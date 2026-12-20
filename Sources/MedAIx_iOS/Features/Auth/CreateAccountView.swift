import AuthenticationServices
import SwiftUI

public struct CreateAccountView: View {
    @Environment(\.appPalette) private var palette

    private let auth: AuthController
    private let onSwitchToSignIn: () -> Void

    @State private var fullName = ""
    @State private var email = ""
    @State private var password = ""
    @State private var dateOfBirth = Calendar.current.date(byAdding: .year, value: -28, to: Date()) ?? Date()
    @State private var sexAtBirth = "prefer_not_to_say"
    @State private var consentTerms = false
    @State private var consentHealth = false
    @State private var isBusy = false
    @State private var errorMessage: String?

    public init(auth: AuthController, onSwitchToSignIn: @escaping () -> Void) {
        self.auth = auth
        self.onSwitchToSignIn = onSwitchToSignIn
    }

    private var hasMinLength: Bool { password.count >= 10 }
    private var hasUppercase: Bool { password.range(of: "[A-Z]", options: .regularExpression) != nil }
    private var hasLowercase: Bool { password.range(of: "[a-z]", options: .regularExpression) != nil }
    private var hasDigit: Bool { password.range(of: "[0-9]", options: .regularExpression) != nil }
    private var isAdult: Bool {
        let years = Calendar.current.dateComponents([.year], from: dateOfBirth, to: Date()).year ?? 0
        return years >= 18
    }

    private var canSubmit: Bool {
        let trimmedName = fullName.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmedName.count >= 2 && trimmedName.count <= 60
            && email.contains("@")
            && hasMinLength && hasUppercase && hasLowercase && hasDigit
            && isAdult && consentTerms && consentHealth
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: AppSpace.xl) {
            VStack(alignment: .leading, spacing: AppSpace.xs) {
                Text("Create account")
                    .font(AppTypography.h1)
                    .foregroundStyle(palette.text)
                Text("Step 1 of 3 · Account basics")
                    .font(AppTypography.small)
                    .foregroundStyle(palette.muted)
            }

            AppCard(depth: .raised) {
                VStack(alignment: .leading, spacing: AppSpace.xl) {
                    AppTextField(label: "Full name", placeholder: "Alex Rivera", text: $fullName)

                    AppTextField(
                        label: "Email",
                        placeholder: "you@example.com",
                        text: $email,
                        keyboardType: .emailAddress,
                        autocapitalization: .never
                    )

                    VStack(alignment: .leading, spacing: AppSpace.sm) {
                        AppTextField(
                            label: "Password",
                            placeholder: "At least 10 characters",
                            text: $password,
                            isSecure: true,
                            autocapitalization: .never
                        )
                        passwordCheck("At least 10 characters", met: hasMinLength)
                        passwordCheck("One uppercase letter", met: hasUppercase)
                        passwordCheck("One lowercase letter", met: hasLowercase)
                        passwordCheck("One number", met: hasDigit)
                    }

                    VStack(alignment: .leading, spacing: AppSpace.sm) {
                        Text("Date of birth")
                            .font(AppTypography.smallSemibold)
                            .foregroundStyle(palette.text)
                        DatePicker(
                            "Date of birth",
                            selection: $dateOfBirth,
                            in: (Calendar.current.date(from: DateComponents(year: 1900, month: 1, day: 1)) ?? Date.distantPast)...Date(),
                            displayedComponents: .date
                        )
                        .labelsHidden()
                        if !isAdult {
                            StatusLabel(status: .warn, text: "You must be 18 or older to use MedAIx.")
                        }
                    }

                    VStack(alignment: .leading, spacing: AppSpace.sm) {
                        Text("Sex at birth")
                            .font(AppTypography.smallSemibold)
                            .foregroundStyle(palette.text)
                        HStack(spacing: AppSpace.chipGap) {
                            AppChip("Female", selected: sexAtBirth == "female") { sexAtBirth = "female" }
                            AppChip("Male", selected: sexAtBirth == "male") { sexAtBirth = "male" }
                            AppChip("Prefer not", selected: sexAtBirth == "prefer_not_to_say") { sexAtBirth = "prefer_not_to_say" }
                        }
                    }

                    VStack(alignment: .leading, spacing: AppSpace.md) {
                        HStack(spacing: AppSpace.lg) {
                            Text("I agree to the Terms and Privacy Policy")
                                .font(AppTypography.small)
                                .foregroundStyle(palette.text)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            AppSwitch(isOn: $consentTerms, accessibilityLabel: "Agree to Terms and Privacy Policy")
                        }

                        HStack(spacing: AppSpace.lg) {
                            Text("I consent to MedAIx processing my health data to explain reports")
                                .font(AppTypography.small)
                                .foregroundStyle(palette.text)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            AppSwitch(isOn: $consentHealth, accessibilityLabel: "Consent to health data processing")
                        }
                    }

                    if let errorMessage {
                        StatusLabel(status: .error, text: errorMessage)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    PrimaryButton("Create account", isLoading: isBusy) {
                        Task { await submit() }
                    }
                    .disabled(!canSubmit)

                    SocialAuthButtons(
                        isBusy: isBusy,
                        onApple: { Task { await performAppleSignIn() } },
                        onGoogle: { Task { await performGoogleSignIn() } }
                    )

                    LinkButton("Already have an account? Sign in") {
                        onSwitchToSignIn()
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
    }

    private func passwordCheck(_ text: String, met: Bool) -> some View {
        HStack(spacing: AppSpace.sm) {
            Image(systemName: met ? "checkmark.circle.fill" : "circle")
                .font(.system(size: 13))
                .foregroundStyle(met ? palette.ok : palette.muted)
            Text(text)
                .font(AppTypography.small)
                .foregroundStyle(met ? palette.ok : palette.muted)
        }
    }

    private func submit() async {
        isBusy = true
        errorMessage = nil
        defer { isBusy = false }
        let handoff = SignUpHandoff(
            name: fullName.trimmingCharacters(in: .whitespacesAndNewlines),
            dateOfBirth: AppDateFormatting.isoDay(from: dateOfBirth),
            sexAtBirth: sexAtBirth,
            consentAccepted: true
        )
        do {
            try await auth.signUp(email: email, password: password, handoff: handoff)
            AppHaptics.shared.success()
        } catch {
            AppHaptics.shared.error()
            errorMessage = error.localizedDescription
        }
    }

    private func performAppleSignIn() async {
        isBusy = true
        errorMessage = nil
        defer { isBusy = false }
        do {
            try await auth.signInWithApple()
            AppHaptics.shared.success()
        } catch let socialError as SocialAuthError where socialError.isCancelled {
            return
        } catch let error as ASAuthorizationError where error.code.rawValue == 1000 {
            errorMessage = "Sign in with Apple requires a paid Apple Developer provisioning profile. Use Email/Password or Google Sign-In instead."
        } catch {
            AppHaptics.shared.error()
            errorMessage = error.localizedDescription
        }
    }

    private func performGoogleSignIn() async {
        isBusy = true
        errorMessage = nil
        defer { isBusy = false }
        do {
            try await auth.signInWithGoogle()
            AppHaptics.shared.success()
        } catch let socialError as SocialAuthError where socialError.isCancelled {
            return
        } catch {
            AppHaptics.shared.error()
            errorMessage = error.localizedDescription
        }
    }
}
