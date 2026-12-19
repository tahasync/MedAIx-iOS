import Foundation

public actor WellnessOfflineStore {
    private let defaults = UserDefaults.standard
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init() {}

    private func pendingKey(userId: String) -> String {
        "wellness.v1.\(userId).pending"
    }

    private func dayKey(userId: String, day: String) -> String {
        "wellness.v1.\(userId).day.\(day)"
    }

    public func loadPending(userId: String) -> [WellnessLogRequestDTO] {
        guard let data = defaults.data(forKey: pendingKey(userId: userId)),
              let list = try? decoder.decode([WellnessLogRequestDTO].self, from: data)
        else { return [] }
        return list
    }

    public func savePending(_ items: [WellnessLogRequestDTO], userId: String) {
        if let data = try? encoder.encode(items) {
            defaults.set(data, forKey: pendingKey(userId: userId))
        }
    }

    public func enqueue(_ item: WellnessLogRequestDTO, userId: String) {
        var list = loadPending(userId: userId)
        list.removeAll { $0.clientId == item.clientId }
        list.append(item)
        savePending(list, userId: userId)
    }

    public func removePending(clientId: String, userId: String) -> Bool {
        var list = loadPending(userId: userId)
        let before = list.count
        list.removeAll { $0.clientId == clientId }
        if list.count != before {
            savePending(list, userId: userId)
            return true
        }
        return false
    }

    public func loadDay(userId: String, day: String) -> WellnessDay? {
        guard let data = defaults.data(forKey: dayKey(userId: userId, day: day)),
              let cached = try? decoder.decode(WellnessDay.self, from: data)
        else { return nil }
        return cached
    }

    public func saveDay(_ snapshot: WellnessDay, userId: String) {
        if let data = try? encoder.encode(snapshot) {
            defaults.set(data, forKey: dayKey(userId: userId, day: snapshot.date))
        }
    }

    public func applyPending(userId: String, onto base: WellnessDay, isOffline: Bool) -> WellnessDay {
        let pending = loadPending(userId: userId)
        let matching = pending.filter { String($0.occurredAt.prefix(10)) == base.date }

        var water = base.waterMl
        var steps = base.steps
        var exerciseMinutes = base.exerciseMinutes
        var exerciseLabel = base.exerciseLabel
        var checkIn = base.checkIn
        var sleepMinutes = base.sleepMinutes

        for entry in matching {
            switch entry.type {
            case "water":
                water = min(6000, water + entry.value)
            case "steps":
                steps = min(100000, steps + entry.value)
            case "exercise":
                exerciseMinutes = min(480, exerciseMinutes + entry.value)
                if let label = entry.label, !label.isEmpty {
                    exerciseLabel = label
                }
            case "checkin":
                checkIn = WellnessCheckInDTO(score: entry.value, note: entry.note)
            case "sleep":
                sleepMinutes = entry.value
            default:
                break
            }
        }

        return WellnessDay(
            date: base.date,
            waterMl: water,
            waterGoalMl: base.waterGoalMl,
            waterGoalNote: base.waterGoalNote,
            steps: steps,
            stepGoal: base.stepGoal,
            stepGoalNote: base.stepGoalNote,
            exerciseLabel: exerciseLabel,
            exerciseMinutes: exerciseMinutes,
            checkIn: checkIn,
            sleepMinutes: sleepMinutes,
            dailyTip: base.dailyTip,
            pendingSyncCount: pending.count,
            isOffline: isOffline
        )
    }

    public func clearAll(userId: String) {
        let prefix = "wellness.v1.\(userId)."
        for key in defaults.dictionaryRepresentation().keys where key.hasPrefix(prefix) {
            defaults.removeObject(forKey: key)
        }
    }
}
