import Foundation
#if canImport(UserNotifications)
import UserNotifications
#endif

/// Device-local, deterministic reminder scheduling backed by `UNUserNotificationCenter`.
/// Mirrors `MedAIx/app/lib/features/settings/data/reminder_scheduler.dart`.
@MainActor
public final class ReminderScheduler {
    public static let shared = ReminderScheduler()
    private let defaults = UserDefaults.standard
    private let settingsKey = "medaix.reminders.v1"

    private init() {}

    public func loadSettings() -> ReminderSettings {
        guard let data = defaults.data(forKey: settingsKey),
              let decoded = try? JSONDecoder().decode(ReminderSettings.self, from: data)
        else { return ReminderSettings() }
        return decoded
    }

    public func saveSettings(_ settings: ReminderSettings) {
        if let data = try? JSONEncoder().encode(settings) {
            defaults.set(data, forKey: settingsKey)
        }
    }

    public func hydrationReminderMinutes(
        settings: ReminderSettings,
        fastingEnabled: Bool,
        fastingStart: String,
        fastingEnd: String
    ) -> [Int] {
        guard settings.water else { return [] }
        if fastingEnabled, let start = parseHHMM(fastingStart), let end = parseHHMM(fastingEnd) {
            return [max(0, min(1439, start - 30)), (end + 30) % 1440]
        }
        let interval = max(1, min(6, settings.waterIntervalHours))
        var result: [Int] = []
        var hour = 9
        while hour <= 21 {
            result.append(hour * 60)
            hour += interval
        }
        return result
    }

    public func sync(
        settings: ReminderSettings,
        fastingEnabled: Bool = false,
        fastingStart: String = "05:00",
        fastingEnd: String = "18:30"
    ) async -> Bool {
        saveSettings(settings)
        #if canImport(UserNotifications)
        let center = UNUserNotificationCenter.current()
        let granted = (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
        center.removeAllPendingNotificationRequests()
        guard granted else { return false }

        if settings.water {
            let minutesList = hydrationReminderMinutes(
                settings: settings,
                fastingEnabled: fastingEnabled,
                fastingStart: fastingStart,
                fastingEnd: fastingEnd
            )
            for (index, minute) in minutesList.enumerated() {
                let title = fastingEnabled
                    ? (index == 0 ? "Hydrate before your fast" : "Hydrate after your fast")
                    : "Time for water"
                let body = fastingEnabled
                    ? (index == 0 ? "Have water before your fasting window begins." : "Your fasting window has ended. Drink when you are ready.")
                    : "Have a glass of water when it suits you."
                await scheduleDaily(id: "medaix.water.\(index)", hour: minute / 60, minute: minute % 60, title: title, body: body)
            }
        }

        if settings.movement {
            let hour = max(6, min(22, settings.movementHour))
            await scheduleDaily(id: "medaix.movement", hour: hour, minute: 0, title: "Take a movement break", body: "A short walk or stretch counts.")
        }

        if settings.sleep {
            let hour = max(18, min(23, settings.sleepHour))
            await scheduleDaily(id: "medaix.sleep", hour: hour, minute: 0, title: "Wind down for sleep", body: "A steady bedtime can support your routine.")
        }

        if settings.medicines {
            await scheduleDaily(id: "medaix.medicines", hour: 8, minute: 0, title: "Medicine reminder", body: "Check your medication plan.")
        }
        return true
        #else
        return false
        #endif
    }

    public func notifyGoalComplete(goal: String) async {
        #if canImport(UserNotifications)
        let center = UNUserNotificationCenter.current()
        let content = UNMutableNotificationContent()
        content.title = "Daily goal complete"
        content.body = "You reached your \(goal) goal today."
        content.sound = .default
        let request = UNNotificationRequest(identifier: "medaix.goal.\(goal)", content: content, trigger: nil)
        try? await center.add(request)
        #endif
    }

    #if canImport(UserNotifications)
    private func scheduleDaily(id: String, hour: Int, minute: Int, title: String, body: String) async {
        let center = UNUserNotificationCenter.current()
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default

        var dateComponents = DateComponents()
        dateComponents.hour = hour
        dateComponents.minute = minute
        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
        let request = UNNotificationRequest(identifier: id, content: content, trigger: trigger)
        try? await center.add(request)
    }
    #endif

    private func parseHHMM(_ raw: String) -> Int? {
        let parts = raw.split(separator: ":")
        guard parts.count == 2, let h = Int(parts[0]), let m = Int(parts[1]), (0..<24).contains(h), (0..<60).contains(m) else {
            return nil
        }
        return h * 60 + m
    }
}
