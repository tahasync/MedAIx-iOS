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
