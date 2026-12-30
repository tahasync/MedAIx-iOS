import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

public struct RootAppView: View {
    @Environment(\.colorScheme) private var systemColorScheme
    @State private var container = AppContainer()
    @State private var splashDone = false

    public init() {}

    private var effectiveScheme: ColorScheme {
        container.settings.themePreference.colorScheme ?? systemColorScheme
    }

    public var body: some View {
        let palette = AppPalette.forScheme(effectiveScheme)

        Group {
            if !splashDone {
                BootSplashView {
                    withAnimation(.easeOut(duration: AppMotion.slow)) {
                        splashDone = true
                    }
                }
            } else {
                switch container.auth.state {
                case .signedOut:
                    SignInView(auth: container.auth, settings: container.settings)
                case .needsEmailVerification(let email):
                    VerifyEmailView(email: email, auth: container.auth)
                case .signedIn:
                    AppShellView(container: container)
                }
            }
        }
        .preferredColorScheme(container.settings.themePreference.colorScheme)
        .dynamicTypeSize(.small ... .accessibility3)
        .environment(\.appPalette, palette)
    }
}

public struct AppShellView: View {
    @Environment(\.appPalette) private var palette

    @Bindable private var container: AppContainer
    @State private var profile: PatientProfile?
    @State private var isLoadingProfile = true
    @State private var profileError: String?
    @State private var isSessionExpired = false
    @State private var keyboardVisible = false
    @State private var showUpdateSheet = false

    public init(container: AppContainer) {
        self.container = container
    }

    public var body: some View {
        Group {
            if isLoadingProfile {
                VStack(spacing: AppSpace.xl) {
                    BrandMark(size: 40)
                    ProgressView().tint(palette.primary)
                    Text("Loading your account…")
                        .font(AppTypography.small)
                        .foregroundStyle(palette.muted)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(palette.background.ignoresSafeArea())
            } else if isSessionExpired {
                AppScreen(insetForNav: false) {
                    ErrorCardView(
                        title: "Session expired",
                        message: "Please sign in again to keep your health records secure.",
                        primaryTitle: "Sign in again",
                        primaryAction: { container.auth.expireSession() }
                    )
                    .padding(.top, AppSpace.huge)
                }
            } else if let profileError, profile == nil {
                AppScreen(insetForNav: false) {
                    ErrorCardView(
                        title: "Couldn't load your profile",
                        message: profileError,
                        primaryTitle: "Try again",
                        primaryAction: { Task { await loadProfile() } },
                        secondaryTitle: "Sign out",
                        secondaryAction: { container.auth.signOut() }
                    )
                    .padding(.top, AppSpace.huge)
                }
            } else if let profile, !profile.onboardingComplete && !container.settings.onboardingSeen {
                OnboardingView(
                    initialProfile: profile,
                    handoff: container.auth.signUpHandoff,
                    onSave: { draft in
                        let updated = try await container.profileRepository.updateProfile(draft)
                        self.profile = updated
                        container.auth.signUpHandoff = nil
                        return updated
                    },
                    onComplete: { goToUpload in
                        container.settings.onboardingSeen = true
                        if goToUpload {
                            container.router.openUpload()
                        }
                    }
                )
            } else {
                tabbedShell
            }
        }
        .task(id: container.auth.state) {
            container.fastingStore.switchUser(container.auth.currentUserId)
            container.healthKit.switchUser(container.auth.currentUserId)
            await loadProfile()
            if container.features.healthKitEnabled {
                await container.healthKit.syncIfDue(wellnessRepository: container.wellnessRepository)
            }
            if !container.updateChecker.hasPromptedThisSession,
               await container.updateChecker.checkForUpdate() != nil
            {
                showUpdateSheet = true
            }
        }
        .sheet(isPresented: $showUpdateSheet) {
            if let update = container.updateChecker.availableUpdate {
                UpdatePromptView(
                    installed: container.updateChecker.installedVersion,
                    update: update,
                    onRemindLater: { container.updateChecker.dismissPrompt() }
                )
                .environment(\.appPalette, palette)
            }
        }
        #if canImport(UIKit)
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in
            keyboardVisible = true
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
            keyboardVisible = false
        }
        #endif
    }

    private var tabbedShell: some View {
        @Bindable var router = container.router

        return ZStack(alignment: .bottom) {
            VStack(spacing: 0) {
                if let banner = container.activeBanner {
                    AppBannerView(banner: banner)
                }

                Group {
                    switch router.selectedTab {
                    case .home:
                        NavigationStack(path: $router.homePath) {
                            HomeView(
                                container: container,
                                profile: profile,
                                isFastingToday: container.fastingStore.isFasting()
                            )
                            .navigationDestination(for: AppRoute.self, destination: destinationView)
                        }
                    case .reports:
                        NavigationStack(path: $router.reportsPath) {
                            ReportsListView(container: container)
                                .navigationDestination(for: AppRoute.self, destination: destinationView)
                        }
                    case .wellness:
                        NavigationStack(path: $router.wellnessPath) {
                            WellnessView(container: container)
                                .navigationDestination(for: AppRoute.self, destination: destinationView)
                        }
                    case .settings:
                        NavigationStack(path: $router.settingsPath) {
                            SettingsView(container: container)
                                .navigationDestination(for: AppRoute.self, destination: destinationView)
                        }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }

            VStack(spacing: AppSpace.sm) {
                if let toast = container.toast.current {
                    ToastView(toast: toast) {
                        container.toast.triggerAction()
                    }
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }

                if !keyboardVisible {
                    FloatingNav(selectedTab: $router.selectedTab) { tab in
                        router.popToRoot(tab)
                    }
                }
            }
        }
        .background(palette.background.ignoresSafeArea())
        .healthKitForegroundSync(container: container)
    }

    @ViewBuilder
    private func destinationView(for route: AppRoute) -> some View {
        switch route {
        case .uploadReport:
            UploadReportView(container: container)
        case .reportDetail(let id):
            ReportDetailView(reportId: id, container: container)
        case .trendsOverview:
            TrendsOverviewView(container: container)
        case .trendDetail(let marker):
            TrendDetailView(marker: marker, container: container)
        case .meds:
            MedsListView(container: container)
        case .scanLabel:
            ScanLabelView(container: container)
        case .gallery:
            GalleryView(container: container)
        case .doctorMatch:
            DoctorView(container: container)
        case .share:
            ShareView(container: container)
        case .doctorPortal(let code):
            DoctorPortalView(code: code, container: container)
        case .reminders:
            RemindersView(container: container)
        case .profile:
            ProfileView(container: container) { updated in
                self.profile = updated
            }
        case .terms:
            TermsView()
        case .privacy:
            PrivacyView()
        case .support:
            SupportView()
        }
    }

    private func loadProfile() async {
        isLoadingProfile = true
        profileError = nil
        isSessionExpired = false
        defer { isLoadingProfile = false }

        do {
            profile = try await container.profileRepository.getProfile()
        } catch let err as APIError where err.isUnauthorized {
            isSessionExpired = true
        } catch {
            profileError = error.localizedDescription
        }
    }
}
