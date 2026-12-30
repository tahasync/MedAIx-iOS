import Foundation

/// Persists a compact snapshot of today's wellness totals in `UserDefaults`
/// (and an optional App Group suite when a WidgetKit extension is configured),
/// mirroring `MedAIx/app/lib/features/wellness/data/wellness_widget_service.dart`.
public final class WellnessWidgetSnapshotStore: Sendable {
    public static let appGroupIdentifier = "group.com.tahasync.medaix"
    public static let snapshotKey = "wellness.v1.widget.snapshot"
    public static let activeUserKey = "wellness.v1.active-user-id"

    public init() {}

    private func resolvedDefaults() -> UserDefaults {
        UserDefaults(suiteName: Self.appGroupIdentifier) ?? .standard
    }

    public func saveSnapshot(day: WellnessDay, userId: String, sourceLabel: String = "") {
        let defaults = resolvedDefaults()
        defaults.set(userId, forKey: Self.activeUserKey)

        let payload: [String: Any] = [
            "waterMl": day.waterMl,
            "waterGoalMl": day.waterGoalMl ?? 0,
            "steps": day.steps,
            "stepsGoal": day.stepGoal,
            "sleepMinutes": day.sleepMinutes ?? 0,
            "exerciseMinutes": day.exerciseMinutes,
            "habitScore": day.habitScore,
            "lastSyncedLabel": sourceLabel,
            "date": day.date,
        ]
        defaults.set(payload, forKey: Self.snapshotKey)
    }

    public func clearSnapshot() {
        let defaults = resolvedDefaults()
        defaults.removeObject(forKey: Self.activeUserKey)
        defaults.removeObject(forKey: Self.snapshotKey)
    }
}
