import Foundation
import Observation
#if canImport(HealthKit)
import HealthKit
#endif

public struct HealthSnapshot: Equatable, Sendable {
    public let steps: Int
    public let sleepMinutes: Int
    public let activeMinutes: Int
    public let syncedAt: Date
}

/// Reads steps, sleep, and active movement minutes from Apple HealthKit and syncs
/// daily totals to the MedAIx backend (`/wellness/imported-steps/{day}`,
/// `/wellness/imported-sleep/{day}`). Mirrors `health_connect_repository.dart`.
@MainActor
@Observable
public final class HealthKitRepository {
    public private(set) var isAvailable: Bool = false
    public private(set) var isConnected: Bool = false
    public private(set) var lastSyncedAt: Date?
    public private(set) var lastSnapshot: HealthSnapshot?
    public private(set) var isSyncing: Bool = false
    public private(set) var statusMessage: String?

    private let defaults = UserDefaults.standard
    private var userId: String

    #if canImport(HealthKit)
    private let healthStore = HKHealthStore()
    #endif

    public init(userId: String) {
        self.userId = userId
        #if canImport(HealthKit)
        self.isAvailable = HKHealthStore.isHealthDataAvailable()
        #else
        self.isAvailable = false
        #endif
        loadPreferences()
    }

    public func switchUser(_ newUserId: String) {
        guard newUserId != userId else { return }
        userId = newUserId
        loadPreferences()
    }

    private func key(_ suffix: String) -> String {
        "wellness.v1.\(userId).healthkit.\(suffix)"
    }

    private func loadPreferences() {
        isConnected = defaults.bool(forKey: key("enabled"))
        if let ts = defaults.object(forKey: key("last_sync")) as? TimeInterval {
            lastSyncedAt = Date(timeIntervalSince1970: ts)
        } else {
            lastSyncedAt = nil
        }
    }

    public func requestAuthorization() async -> Bool {
        #if canImport(HealthKit)
        guard HKHealthStore.isHealthDataAvailable() else {
            statusMessage = "Apple Health is not available on this device."
            return false
        }
        var readTypes: Set<HKObjectType> = []
        if let steps = HKObjectType.quantityType(forIdentifier: .stepCount) {
            readTypes.insert(steps)
        }
        if let activeEnergy = HKObjectType.quantityType(forIdentifier: .activeEnergyBurned) {
            readTypes.insert(activeEnergy)
        }
        if let exerciseTime = HKObjectType.quantityType(forIdentifier: .appleExerciseTime) {
            readTypes.insert(exerciseTime)
        }
        if let sleep = HKObjectType.categoryType(forIdentifier: .sleepAnalysis) {
            readTypes.insert(sleep)
        }
        readTypes.insert(HKObjectType.workoutType())

        do {
            try await healthStore.requestAuthorization(toShare: [], read: readTypes)
            isConnected = true
            defaults.set(true, forKey: key("enabled"))
            statusMessage = "Connected to Apple Health."
            return true
        } catch {
            statusMessage = "Could not connect to Apple Health: \(error.localizedDescription)"
            return false
        }
        #else
        statusMessage = "Apple Health is only available on iOS devices."
        return false
        #endif
    }

    public func disconnect() {
        isConnected = false
        lastSyncedAt = nil
        lastSnapshot = nil
        defaults.set(false, forKey: key("enabled"))
        defaults.removeObject(forKey: key("last_sync"))
        statusMessage = "Disconnected from Apple Health."
    }

    public func syncIfDue(
        wellnessRepository: any WellnessRepository,
        force: Bool = false
    ) async {
        guard isAvailable, isConnected, !isSyncing else { return }
        if !force, let lastSyncedAt, Date().timeIntervalSince(lastSyncedAt) < 300 {
            return
        }
        isSyncing = true
        defer { isSyncing = false }

        #if canImport(HealthKit)
        let todayStr = AppDateFormatting.isoDay()
        let steps = await fetchTodaySteps()
        let sleepMinutes = await fetchTodaySleepMinutes()
        let activeMinutes = await fetchTodayExerciseMinutes()

        let now = Date()
        let snapshot = HealthSnapshot(
            steps: steps,
            sleepMinutes: sleepMinutes,
            activeMinutes: activeMinutes,
            syncedAt: now
        )
        self.lastSnapshot = snapshot
        self.lastSyncedAt = now
        defaults.set(now.timeIntervalSince1970, forKey: key("last_sync"))

        if steps > 0 {
            _ = try? await wellnessRepository.replaceImportedSteps(day: todayStr, steps: steps)
        }
        if sleepMinutes > 0 {
            _ = try? await wellnessRepository.replaceImportedSleep(day: todayStr, minutes: sleepMinutes, source: "Apple Health")
        }
        statusMessage = "Synced \(steps.formatted()) steps" + (sleepMinutes > 0 ? " · \(String(format: "%.1f", Double(sleepMinutes) / 60.0)) h sleep" : "")
        #endif
    }

    public func deleteImportedData(wellnessRepository: any WellnessRepository) async throws -> Int {
        let count = try await wellnessRepository.deleteImportedHealth()
        lastSnapshot = nil
        lastSyncedAt = nil
        defaults.removeObject(forKey: key("last_sync"))
        statusMessage = "Deleted \(count) imported health record(s)."
        return count
    }

    #if canImport(HealthKit)
    private func fetchTodaySteps() async -> Int {
        guard let stepType = HKQuantityType.quantityType(forIdentifier: .stepCount) else { return 0 }
        let start = Calendar.current.startOfDay(for: Date())
        let predicate = HKQuery.predicateForSamples(withStart: start, end: Date(), options: .strictStartDate)

        return await withCheckedContinuation { continuation in
            let query = HKStatisticsQuery(quantityType: stepType, quantitySamplePredicate: predicate, options: .cumulativeSum) { _, stats, _ in
                let value = stats?.sumQuantity()?.doubleValue(for: .count()) ?? 0
                continuation.resume(returning: Int(value.rounded()))
            }
            healthStore.execute(query)
        }
    }

    private func fetchTodayExerciseMinutes() async -> Int {
        guard let exerciseType = HKQuantityType.quantityType(forIdentifier: .appleExerciseTime) else { return 0 }
        let start = Calendar.current.startOfDay(for: Date())
        let predicate = HKQuery.predicateForSamples(withStart: start, end: Date(), options: .strictStartDate)

        return await withCheckedContinuation { continuation in
            let query = HKStatisticsQuery(quantityType: exerciseType, quantitySamplePredicate: predicate, options: .cumulativeSum) { _, stats, _ in
                let value = stats?.sumQuantity()?.doubleValue(for: .minute()) ?? 0
                continuation.resume(returning: Int(value.rounded()))
            }
            healthStore.execute(query)
        }
    }

    private func fetchTodaySleepMinutes() async -> Int {
        guard let sleepType = HKCategoryType.categoryType(forIdentifier: .sleepAnalysis) else { return 0 }
        let cal = Calendar.current
        let now = Date()
        // Capture last night's sleep window starting at 18:00 yesterday.
        let yesterday = cal.date(byAdding: .day, value: -1, to: cal.startOfDay(for: now)) ?? now
        let windowStart = cal.date(bySettingHour: 18, minute: 0, second: 0, of: yesterday) ?? yesterday
        let predicate = HKQuery.predicateForSamples(withStart: windowStart, end: now, options: .strictStartDate)

        return await withCheckedContinuation { continuation in
            let query = HKSampleQuery(sampleType: sleepType, predicate: predicate, limit: HKObjectQueryNoLimit, sortDescriptors: nil) { _, samples, _ in
                let categorySamples = (samples as? [HKCategorySample]) ?? []
                var totalSeconds: TimeInterval = 0
                for sample in categorySamples {
                    let isAsleep = sample.value == HKCategoryValueSleepAnalysis.asleepUnspecified.rawValue
                        || sample.value == HKCategoryValueSleepAnalysis.asleepCore.rawValue
                        || sample.value == HKCategoryValueSleepAnalysis.asleepDeep.rawValue
                        || sample.value == HKCategoryValueSleepAnalysis.asleepREM.rawValue
                    if isAsleep {
                        totalSeconds += sample.endDate.timeIntervalSince(sample.startDate)
                    }
                }
                continuation.resume(returning: Int((totalSeconds / 60.0).rounded()))
            }
            healthStore.execute(query)
        }
    }
    #endif
}
