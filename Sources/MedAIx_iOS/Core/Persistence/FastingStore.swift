import Foundation
import Observation

public enum FastingWaterBucket: String, CaseIterable, Sendable {
    case beforeDawn = "before_dawn"
    case duringFast = "during_fast"
    case afterSunset = "after_sunset"

    public var title: String {
        switch self {
        case .beforeDawn: "Before dawn"
        case .duringFast: "During the fast"
        case .afterSunset: "After sunset"
        }
    }
}

@MainActor
@Observable
public final class FastingStore {
    private let defaults = UserDefaults.standard
    private var userId: String

    public var isModeEnabled: Bool {
        didSet { defaults.set(isModeEnabled, forKey: key("enabled")) }
    }

    public var startTime: String {
        didSet { defaults.set(startTime, forKey: key("start")) }
    }

    public var endTime: String {
        didSet { defaults.set(endTime, forKey: key("end")) }
    }

    public var todayVersion: Int = 0

    public init(userId: String) {
        self.userId = userId
        self.isModeEnabled = defaults.bool(forKey: "wellness.v1.\(userId).fasting.enabled")
        self.startTime = defaults.string(forKey: "wellness.v1.\(userId).fasting.start") ?? "05:00"
        self.endTime = defaults.string(forKey: "wellness.v1.\(userId).fasting.end") ?? "18:30"
    }

    public func switchUser(_ newUserId: String) {
        guard newUserId != userId else { return }
        userId = newUserId
        isModeEnabled = defaults.bool(forKey: key("enabled"))
        startTime = defaults.string(forKey: key("start")) ?? "05:00"
        endTime = defaults.string(forKey: key("end")) ?? "18:30"
        todayVersion += 1
    }

    public func isFasting(day: String = AppDateFormatting.isoDay()) -> Bool {
        guard isModeEnabled else { return false }
        return defaults.bool(forKey: key(day))
    }

    public func setFasting(_ fasting: Bool, day: String = AppDateFormatting.isoDay()) {
        defaults.set(fasting, forKey: key(day))
        todayVersion += 1
    }

    public func waterBucket(for date: Date = Date()) -> FastingWaterBucket {
        let cal = Calendar.current
        let nowMinutes = cal.component(.hour, from: date) * 60 + cal.component(.minute, from: date)
        let startMin = parseHHMM(startTime) ?? 300
        let endMin = parseHHMM(endTime) ?? 1110
        if nowMinutes < startMin { return .beforeDawn }
        if nowMinutes < endMin { return .duringFast }
        return .afterSunset
    }

    public func recordWater(ml: Int, day: String = AppDateFormatting.isoDay(), date: Date = Date()) {
        guard isFasting(day: day) else { return }
        let bucket = waterBucket(for: date)
        let k = key("water.\(day).\(bucket.rawValue)")
        let current = defaults.integer(forKey: k)
        defaults.set(max(0, current + ml), forKey: k)
        todayVersion += 1
    }

    public func waterInBucket(_ bucket: FastingWaterBucket, day: String = AppDateFormatting.isoDay()) -> Int {
        defaults.integer(forKey: key("water.\(day).\(bucket.rawValue)"))
    }

    private func key(_ suffix: String) -> String {
        "wellness.v1.\(userId).fasting.\(suffix)"
    }

    private func parseHHMM(_ raw: String) -> Int? {
        let parts = raw.split(separator: ":")
        guard parts.count == 2, let h = Int(parts[0]), let m = Int(parts[1]), (0..<24).contains(h), (0..<60).contains(m) else {
            return nil
        }
        return h * 60 + m
    }
}

@MainActor
public final class GoalCelebrationStore {
    private let defaults = UserDefaults.standard

    public init() {}

    public func celebrateIfNeeded(goal: String, met: Bool, userId: String, day: String = AppDateFormatting.isoDay()) {
        guard met else { return }
        let key = "wellness.v1.\(userId).celebrated.\(day).\(goal)"
        guard !defaults.bool(forKey: key) else { return }
        defaults.set(true, forKey: key)
        AppHaptics.shared.success()
    }
}
