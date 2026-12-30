import SwiftUI

/// Periodically syncs Apple HealthKit data when the app is active or returns
/// to the foreground (mirrors `health_connect_foreground_sync.dart`).
public struct HealthKitForegroundSyncModifier: ViewModifier {
    @Environment(\.scenePhase) private var scenePhase
    private let container: AppContainer

    public init(container: AppContainer) {
        self.container = container
    }

    public func body(content: Content) -> some View {
        content
            .onChange(of: scenePhase) { _, newPhase in
                guard newPhase == .active,
                      container.features.healthKitEnabled,
                      container.healthKit.isConnected
                else { return }
                Task {
                    await container.healthKit.syncIfDue(wellnessRepository: container.wellnessRepository)
                }
            }
            .task(id: container.healthKit.isConnected) {
                guard container.features.healthKitEnabled,
                      container.healthKit.isConnected
                else { return }
                while !Task.isCancelled {
                    try? await Task.sleep(for: .seconds(300))
                    guard !Task.isCancelled, scenePhase == .active else { continue }
                    await container.healthKit.syncIfDue(wellnessRepository: container.wellnessRepository)
                }
            }
    }
}

public extension View {
    func healthKitForegroundSync(container: AppContainer) -> some View {
        modifier(HealthKitForegroundSyncModifier(container: container))
    }
}
