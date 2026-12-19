import SwiftUI

public struct TermsView: View {
    @Environment(\.appPalette) private var palette
    @Environment(\.dismiss) private var dismiss

    public init() {}

    public var body: some View {
        AppScreen(insetForNav: false) {
            ScreenHeader(title: "Terms of service", onBack: { dismiss() })
            AppCard(depth: .calm) {
                VStack(alignment: .leading, spacing: AppSpace.lg) {
                    Text("Informational Use Only")
                        .font(AppTypography.h3)
                        .foregroundStyle(palette.text)
                    Text("MedAIx translates lab reports into plain language and tracks personal wellness habits. It does not provide medical advice, diagnosis, or treatment. Always consult a qualified clinician regarding lab findings or symptoms.")
                        .font(AppTypography.body)
                        .foregroundStyle(palette.muted)

                    Text("Eligibility & Account Safety")
                        .font(AppTypography.h3)
                        .foregroundStyle(palette.text)
                    Text("You must be at least 18 years old to create an account. You may delete your health data or permanently delete your account at any time from Settings.")
                        .font(AppTypography.body)
                        .foregroundStyle(palette.muted)
                }
            }
            AppDisclaimer()
        }
        .navigationBarBackButtonHidden(true)
    }
}

public struct PrivacyView: View {
    @Environment(\.appPalette) private var palette
    @Environment(\.dismiss) private var dismiss

    public init() {}

    public var body: some View {
        AppScreen(insetForNav: false) {
            ScreenHeader(title: "Privacy policy", onBack: { dismiss() })
            AppCard(depth: .calm) {
                VStack(alignment: .leading, spacing: AppSpace.lg) {
                    Text("What We Store")
                        .font(AppTypography.h3)
                        .foregroundStyle(palette.text)
                    Text("MedAIx stores your account profile, extracted text from uploaded lab reports, and wellness logs you explicitly enter. Authentication tokens are stored securely in the iOS Keychain.")
                        .font(AppTypography.body)
                        .foregroundStyle(palette.muted)

                    Text("Your Control")
                        .font(AppTypography.h3)
                        .foregroundStyle(palette.text)
                    Text("You can clear all health records while keeping your login via Delete my health data, or erase everything permanently via Delete my account.")
                        .font(AppTypography.body)
                        .foregroundStyle(palette.muted)
                }
            }
            AppDisclaimer()
        }
        .navigationBarBackButtonHidden(true)
    }
}

public struct SupportView: View {
    @Environment(\.appPalette) private var palette
    @Environment(\.dismiss) private var dismiss

    public init() {}

    public var body: some View {
        AppScreen(insetForNav: false) {
            ScreenHeader(title: "Support", onBack: { dismiss() })
            AppCard(depth: .calm) {
                VStack(alignment: .leading, spacing: AppSpace.lg) {
                    Text("Need help with a report or your account?")
                        .font(AppTypography.h2)
                        .foregroundStyle(palette.text)
                    Text("For bug reports or account assistance, open an issue on the MedAIx repository or contact the maintainer with your app version (\(AppConfig.appVersion)). Never attach sensitive personal medical documents to public bug reports.")
                        .font(AppTypography.body)
                        .foregroundStyle(palette.muted)
                }
            }
            AppDisclaimer()
        }
        .navigationBarBackButtonHidden(true)
    }
}

public struct FAQSheet: View {
    @Environment(\.appPalette) private var palette
    @Environment(\.dismiss) private var dismiss

    public init() {}

    public var body: some View {
        NavigationStack {
            AppScreen(insetForNav: false) {
                ScreenHeader(title: "FAQ", subtitle: "Common questions")
                AppCard(depth: .calm) {
                    VStack(alignment: .leading, spacing: AppSpace.lg) {
                        qa("Why did my first request take a few seconds?", "The MedAIx backend runs on Render and can take a few seconds to wake up after sitting idle. MedAIx retries automatically.")
                        qa("What files can I upload?", "English lab reports as JPG, PNG, or PDF up to 12 MB.")
                        qa("Does Wellness work offline?", "Yes. Water, steps, movement, sleep, and check-ins queue locally and sync automatically when you reconnect.")
                    }
                }
                PrimaryButton("Done") { dismiss() }
                    .padding(.top, AppSpace.xl)
            }
        }
    }

    private func qa(_ q: String, _ a: String) -> some View {
        VStack(alignment: .leading, spacing: AppSpace.xs) {
            Text(q).font(AppTypography.h3).foregroundStyle(palette.text)
            Text(a).font(AppTypography.body).foregroundStyle(palette.muted)
        }
    }
}

public struct TroubleshootingSheet: View {
    @Environment(\.appPalette) private var palette
    @Environment(\.dismiss) private var dismiss

    public init() {}

    public var body: some View {
        NavigationStack {
            AppScreen(insetForNav: false) {
                ScreenHeader(title: "Troubleshooting", subtitle: "Quick fixes")
                AppCard(depth: .calm) {
                    VStack(alignment: .leading, spacing: AppSpace.lg) {
                        tip("OCR missed some numbers", "Re-scan in bright, even lighting with the page flat, or upload the original PDF from your lab portal.")
                        tip("Can't sign in", "Check that your email is verified and that the Firebase Web API key is configured under More → Backend & Firebase config.")
                    }
                }
                PrimaryButton("Done") { dismiss() }
                    .padding(.top, AppSpace.xl)
            }
        }
    }

    private func tip(_ title: String, _ body: String) -> some View {
        VStack(alignment: .leading, spacing: AppSpace.xs) {
            Text(title).font(AppTypography.h3).foregroundStyle(palette.text)
            Text(body).font(AppTypography.body).foregroundStyle(palette.muted)
        }
    }
}
