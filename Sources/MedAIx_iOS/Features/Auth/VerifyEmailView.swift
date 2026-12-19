import SwiftUI

public struct VerifyEmailView: View {
    @Environment(\.appPalette) private var palette

    private let email: String
    private let auth: AuthController

    @State private var isBusy = false
    @State private var feedback: String?
    @State private var feedbackStatus: ValueStatus = .neutral

    public init(email: String, auth: AuthController) {
        self.email = email
        self.auth = auth
    }

    public var body: some View {
        AppScreen(insetForNav: false) {
            VStack(alignment: .leading, spacing: AppSpace.xl) {
                BrandLockup(width: 150)
                    .padding(.top, AppSpace.md)

                AppCard(depth: .raised) {
                    VStack(alignment: .leading, spacing: AppSpace.lg) {
                        IconTile(systemImage: "envelope.badge", size: 56, iconSize: 24)

                        Text("Verify your email")
                            .font(AppTypography.h1)
                            .foregroundStyle(palette.text)

                        Text("We sent a verification link to \(email). Open the link in your inbox, then come back and tap below.")
                            .font(AppTypography.body)
                            .foregroundStyle(palette.muted)

                        if let feedback {
                            StatusLabel(status: feedbackStatus, text: feedback)
                        }

                        PrimaryButton("I verified my email", isLoading: isBusy) {
                            Task { await checkStatus() }
                        }

                        GhostButton("Send another link", isLoading: isBusy) {
                            Task { await resend() }
                        }

                        LinkButton("Use a different email") {
                            auth.signOut()
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
            }
        }
    }

    private func checkStatus() async {
        isBusy = true
        feedback = nil
        defer { isBusy = false }
        do {
            let verified = try await auth.checkEmailVerified()
            if verified {
                AppHaptics.shared.success()
            } else {
                feedbackStatus = .warn
                feedback = "Not verified yet — check your spam folder or tap again."
            }
        } catch {
            feedbackStatus = .error
            feedback = error.localizedDescription
        }
    }

    private func resend() async {
        isBusy = true
        feedback = nil
        defer { isBusy = false }
        do {
            try await auth.resendVerificationEmail()
            feedbackStatus = .ok
            feedback = "Verification link sent again."
        } catch {
            feedbackStatus = .error
            feedback = error.localizedDescription
        }
    }
}
