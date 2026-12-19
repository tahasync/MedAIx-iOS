import Foundation
import Observation

@MainActor
@Observable
public final class AppContainer {
    public let features = FeatureFlags.sprint6
    public let settings: SettingsStore
    public let networkMonitor: NetworkMonitor
    public let auth: AuthController
    public let router: AppRouter
    public let toast: ToastManager
    public let fastingStore: FastingStore
    public let celebrationStore: GoalCelebrationStore
    public let wellnessOfflineStore: WellnessOfflineStore

    public private(set) var isRetryingServer = false
    public var pendingWellnessSyncCount = 0

    // Live repositories
    public let apiClient: APIClient
    private let liveProfileRepo: APIProfileRepository
    private let liveInsightsRepo: APIInsightsRepository

    // Demo repositories
    private let fakeProfileRepo = FakeProfileRepository()
    private let fakeReportsRepo = FakeReportsRepository()
    private let fakeInsightsRepo = FakeInsightsRepository()
    private let fakeWellnessRepo = FakeWellnessRepository()

    // Pluggable live repos wired in Milestones 4 & 6
    public var liveReportsRepoOverride: (any ReportsRepository)?
    public var liveWellnessRepoOverride: (any WellnessRepository)?

    public var profileRepository: any ProfileRepository {
        auth.isDemoMode ? fakeProfileRepo : liveProfileRepo
    }

    public var reportsRepository: any ReportsRepository {
        if auth.isDemoMode { return fakeReportsRepo }
        return liveReportsRepoOverride ?? fakeReportsRepo
    }

    public var insightsRepository: any InsightsRepository {
        auth.isDemoMode ? fakeInsightsRepo : liveInsightsRepo
    }

    public var wellnessRepository: any WellnessRepository {
        if auth.isDemoMode { return fakeWellnessRepo }
        return liveWellnessRepoOverride ?? fakeWellnessRepo
    }

    public var activeBanner: AppBannerMessage? {
        if networkMonitor.isOffline {
            if pendingWellnessSyncCount > 0 {
                return AppBannerMessage(kind: .offline, text: "You're offline · \(pendingWellnessSyncCount) habit update(s) queued to sync.")
            }
            return AppBannerMessage(kind: .offline, text: "You're offline. Cached data is shown until you reconnect.")
        }
        if isRetryingServer {
            return AppBannerMessage(kind: .retrying, text: "Waking up MedAIx… retrying your request.")
        }
        return nil
    }

    public init() {
        let settings = SettingsStore()
        let keychain = KeychainStore()
        let firebase = FirebaseAuthClient(apiKeyProvider: { [settings] in
            MainActor.assumeIsolated { settings.effectiveFirebaseAPIKey }
        })
        let auth = AuthController(keychain: keychain, firebaseClient: firebase, settings: settings)
        let network = NetworkMonitor()

        self.settings = settings
        self.networkMonitor = network
        self.auth = auth
        self.router = AppRouter()
        self.toast = ToastManager()
        self.fastingStore = FastingStore(userId: auth.currentUserId)
        self.celebrationStore = GoalCelebrationStore()
        let offlineStore = WellnessOfflineStore()
        self.wellnessOfflineStore = offlineStore

        let retryBox = RetryCallbackBox()
        let pendingBox = PendingCountBox()
        let client = APIClient(
            baseURLProvider: {
                MainActor.assumeIsolated { settings.effectiveAPIBaseURL }
            },
            tokenProvider: {
                try await auth.validIDToken()
            },
            onRetryStateChanged: { retrying in
                Task { @MainActor in
                    retryBox.handler?(retrying)
                }
            }
        )
        self.apiClient = client
        self.liveProfileRepo = APIProfileRepository(client: client)
        self.liveInsightsRepo = APIInsightsRepository(client: client)
        self.liveReportsRepoOverride = APIReportsRepository(client: client)
        self.liveWellnessRepoOverride = APIWellnessRepository(
            client: client,
            store: offlineStore,
            userIdProvider: {
                MainActor.assumeIsolated { auth.currentUserId }
            },
            onPendingCountChanged: { count in
                Task { @MainActor in
                    pendingBox.handler?(count)
                }
            }
        )

        retryBox.handler = { [weak self] retrying in
            self?.isRetryingServer = retrying
        }
        pendingBox.handler = { [weak self] count in
            self?.pendingWellnessSyncCount = count
        }
    }
}

@MainActor
private final class RetryCallbackBox {
    var handler: ((Bool) -> Void)?
}

@MainActor
private final class PendingCountBox {
    var handler: ((Int) -> Void)?
}
