import AuthenticationServices
import SwiftUI

public struct SignInView: View {
    @Environment(\.appPalette) private var palette

    private let auth: AuthController
    private let settings: SettingsStore

    @State private var isCreatingAccount = false
    @State private var email = ""
    @State private var password = ""
    @State private var isBusy = false
    @State private var errorMessage: String?
    @State private var showConfigSheet = false

    public init(auth: AuthController, settings: SettingsStore) {
        self.auth = auth
        self.settings = settings
    }

    public var body: some View {
        AppScreen(insetForNav: false) {
            VStack(alignment: .leading, spacing: AppSpace.xl) {
                HStack {
                    BrandLockup(width: 150)
                    Spacer()
                    AppIconButton(systemImage: "gearshape", accessibilityLabel: "Connection settings") {
                        showConfigSheet = true
                    }
                }
                .padding(.top, AppSpace.md)

                if isCreatingAccount {
                    CreateAccountView(
                        auth: auth,
                        onSwitchToSignIn: { isCreatingAccount = false }
                    )
                } else {
                    signInForm
                }

                AppDisclaimer()
            }
        }
        .sheet(isPresented: $showConfigSheet) {
            ConnectionConfigSheet(settings: settings)
                .environment(\.appPalette, palette)
        }
        .safeAreaPadding(.top, AppSpace.sm)
    }

    private var signInForm: some View {
        VStack(alignment: .leading, spacing: AppSpace.xl) {
            VStack(alignment: .leading, spacing: AppSpace.xs) {
                Text("Welcome back")
                    .font(AppTypography.h1)
                    .foregroundStyle(palette.text)
                Text("Sign in to view your lab reports, trends, and daily habits.")
                    .font(AppTypography.body)
                    .foregroundStyle(palette.muted)
            }

            AppCard(depth: .raised) {
                VStack(alignment: .leading, spacing: AppSpace.xl) {
                    AppTextField(
                        label: "Email",
                        placeholder: "you@example.com",
                        text: $email,
                        keyboardType: .emailAddress,
                        autocapitalization: .never
                    )

                    AppTextField(
                        label: "Password",
                        placeholder: "Your password",
                        text: $password,
                        isSecure: true,
                        autocapitalization: .never
                    )

                    if let errorMessage {
                        StatusLabel(status: .error, text: errorMessage)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    PrimaryButton("Sign in", isLoading: isBusy) {
                        Task { await performSignIn() }
                    }
                    .disabled(email.trimmingCharacters(in: .whitespaces).isEmpty || password.isEmpty)

                    SocialAuthButtons(
                        isBusy: isBusy,
                        onApple: { Task { await performAppleSignIn() } },
                        onGoogle: { Task { await performGoogleSignIn() } }
                    )

                    GhostButton("Create an account") {
                        errorMessage = nil
                        isCreatingAccount = true
                    }
                }
            }

            AppCard(depth: .calm) {
                VStack(alignment: .leading, spacing: AppSpace.md) {
                    CardTag(systemImage: "sparkles", text: "Try without an account", color: palette.primary)
                    Text("Explore sample lab reports, Swift Charts trends, and wellness tracking offline in Demo Mode.")
                        .font(AppTypography.small)
                        .foregroundStyle(palette.muted)
                    GhostButton("Open Demo Mode", compact: true) {
                        auth.enterDemoMode()
                    }
                }
            }
        }
    }

    private func performSignIn() async {
        isBusy = true
        errorMessage = nil
        defer { isBusy = false }
        do {
            try await auth.signIn(email: email, password: password)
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

public struct SocialAuthButtons: View {
    @Environment(\.appPalette) private var palette

    let isBusy: Bool
    let onApple: () -> Void
    let onGoogle: () -> Void

    public init(isBusy: Bool, onApple: @escaping () -> Void, onGoogle: @escaping () -> Void) {
        self.isBusy = isBusy
        self.onApple = onApple
        self.onGoogle = onGoogle
    }

    public var body: some View {
        VStack(spacing: AppSpace.md) {
            HStack(spacing: AppSpace.md) {
                Rectangle().fill(palette.hairline).frame(height: 1)
                Text("or")
                    .font(AppTypography.small)
                    .foregroundStyle(palette.muted)
                Rectangle().fill(palette.hairline).frame(height: 1)
            }
            .padding(.vertical, AppSpace.xs)

            Button {
                guard !isBusy else { return }
                AppHaptics.shared.light()
                onApple()
            } label: {
                ClaySurface(
                    depth: .raised,
                    radius: AppRadius.pill,
                    fill: palette.isDark ? Color.white : BrandPalette.ink
                ) {
                    HStack(spacing: AppSpace.md) {
                        Image(systemName: "apple.logo")
                            .font(.system(size: 17, weight: .semibold))
                        Text("Continue with Apple")
                            .font(AppTypography.button)
                    }
                    .foregroundStyle(palette.isDark ? BrandPalette.ink : Color.white)
                    .frame(maxWidth: .infinity, minHeight: AppSize.button)
                }
            }
            .buttonStyle(PressableButtonStyle())
            .disabled(isBusy)

            GhostButton("Continue with Google", systemImage: "globe", isLoading: false, action: onGoogle)
                .disabled(isBusy)
        }
    }
}

public struct ConnectionConfigSheet: View {
    @Environment(\.appPalette) private var palette
    @Environment(\.dismiss) private var dismiss

    @Bindable private var settings: SettingsStore

    public init(settings: SettingsStore) {
        self.settings = settings
    }

    public var body: some View {
        NavigationStack {
            AppScreen(insetForNav: false) {
                ScreenHeader(title: "Connection", subtitle: "Override API URL or Firebase Web API key locally.")

                AppCard(depth: .calm) {
                    VStack(alignment: .leading, spacing: AppSpace.xl) {
                        AppTextField(
                            label: "API Base URL",
                            placeholder: AppConfig.defaultAPIBaseURL,
                            text: $settings.apiBaseURLOverride,
                            keyboardType: .URL,
                            autocapitalization: .never
                        )

                        AppTextField(
                            label: "Firebase Web API Key",
                            placeholder: "Paste Firebase Web API key",
                            text: $settings.firebaseAPIKeyOverride,
                            isSecure: true,
                            autocapitalization: .never
                        )

                        AppTextField(
                            label: "Google iOS Client ID",
                            placeholder: "123456789-abc.apps.googleusercontent.com",
                            text: $settings.googleIOSClientIDOverride,
                            autocapitalization: .never
                        )

                        Text("Stored only on this device. Leave blank to use defaults.")
                            .font(AppTypography.small)
                            .foregroundStyle(palette.muted)

                        PrimaryButton("Done") { dismiss() }
                    }
                }
            }
        }
    }
}
