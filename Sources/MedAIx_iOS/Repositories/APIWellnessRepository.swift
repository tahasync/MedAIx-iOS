import Foundation

public final class APIWellnessRepository: WellnessRepository {
    private let client: APIClient
    private let store: WellnessOfflineStore
    private let userIdProvider: @Sendable () async -> String
    private let onPendingCountChanged: @Sendable (Int) -> Void

    public init(
        client: APIClient,
        store: WellnessOfflineStore,
        userIdProvider: @escaping @Sendable () async -> String,
        onPendingCountChanged: @escaping @Sendable (Int) -> Void = { _ in }
    ) {
        self.client = client
        self.store = store
        self.userIdProvider = userIdProvider
        self.onPendingCountChanged = onPendingCountChanged
    }

    public func today() async throws -> WellnessDay {
        await flushPending()
        let userId = await userIdProvider()
        let dayStr = AppDateFormatting.isoDay()
        let offset = AppDateFormatting.currentTimezoneOffsetMinutes()

        do {
            let dto: WellnessDayDTO = try await client.get(
                "/wellness/log",
                query: [
                    URLQueryItem(name: "day", value: dayStr),
                    URLQueryItem(name: "timezone_offset_minutes", value: "\(offset)"),
                ]
            )
            let fresh = WellnessDay(dto: dto)
            await store.saveDay(fresh, userId: userId)
            let merged = await store.applyPending(userId: userId, onto: fresh, isOffline: false)
            onPendingCountChanged(merged.pendingSyncCount)
            return merged
        } catch {
            if let cached = await store.loadDay(userId: userId, day: dayStr) {
                let merged = await store.applyPending(userId: userId, onto: cached, isOffline: true)
                onPendingCountChanged(merged.pendingSyncCount)
                return merged
            }
            let fallback = WellnessDay(date: dayStr, isOffline: true)
            let merged = await store.applyPending(userId: userId, onto: fallback, isOffline: true)
            onPendingCountChanged(merged.pendingSyncCount)
            return merged
        }
    }

    public func week() async throws -> [WellnessDay] {
        await flushPending()
        let userId = await userIdProvider()
        let todayStr = AppDateFormatting.isoDay()
        let offset = AppDateFormatting.currentTimezoneOffsetMinutes()

        do {
            let dto: WellnessWeekDTO = try await client.get(
                "/wellness/week",
                query: [
                    URLQueryItem(name: "end", value: todayStr),
                    URLQueryItem(name: "timezone_offset_minutes", value: "\(offset)"),
                ]
            )
            var result: [WellnessDay] = []
            for item in dto.days {
                let day = WellnessDay(dto: item)
                await store.saveDay(day, userId: userId)
                let merged = await store.applyPending(userId: userId, onto: day, isOffline: false)
                result.append(merged)
            }
            return result
        } catch {
            let cal = Calendar.current
            let now = Date()
            var cachedDays: [WellnessDay] = []
            for offsetDay in (0..<7).reversed() {
                let date = cal.date(byAdding: .day, value: -offsetDay, to: now) ?? now
                let dayStr = AppDateFormatting.isoDay(from: date)
                let base = await store.loadDay(userId: userId, day: dayStr) ?? WellnessDay(date: dayStr, isOffline: true)
                cachedDays.append(await store.applyPending(userId: userId, onto: base, isOffline: true))
            }
            return cachedDays
        }
    }

    public func logWater(ml: Int, clientId: String) async throws -> WellnessDay {
        try await enqueueAndSync(type: "water", value: ml, label: nil, note: nil, clientId: clientId)
    }

    public func logSteps(count: Int, clientId: String) async throws -> WellnessDay {
        try await enqueueAndSync(type: "steps", value: count, label: nil, note: nil, clientId: clientId)
    }

    public func logExercise(label: String, minutes: Int, clientId: String) async throws -> WellnessDay {
        try await enqueueAndSync(type: "exercise", value: minutes, label: label, note: nil, clientId: clientId)
    }

    public func logCheckIn(score: Int, note: String?, clientId: String) async throws -> WellnessDay {
        try await enqueueAndSync(type: "checkin", value: score, label: nil, note: note, clientId: clientId)
    }

    public func logSleep(minutes: Int, clientId: String) async throws -> WellnessDay {
        try await enqueueAndSync(type: "sleep", value: minutes, label: nil, note: nil, clientId: clientId)
    }

    public func replaceImportedSteps(day: String, steps: Int) async throws -> WellnessDay {
        let userId = await userIdProvider()
        let offset = AppDateFormatting.currentTimezoneOffsetMinutes()
        let dto: WellnessDayDTO = try await client.put(
            "/wellness/imported-steps/\(day)",
            body: ImportedStepsRequestDTO(steps: max(0, min(100_000, steps)), timezoneOffsetMinutes: offset)
        )
        let fresh = WellnessDay(dto: dto)
        await store.saveDay(fresh, userId: userId)
        return await store.applyPending(userId: userId, onto: fresh, isOffline: false)
    }

    public func replaceImportedSleep(day: String, minutes: Int, source: String?) async throws -> WellnessDay {
        let userId = await userIdProvider()
        let offset = AppDateFormatting.currentTimezoneOffsetMinutes()
        let dto: WellnessDayDTO = try await client.put(
            "/wellness/imported-sleep/\(day)",
            body: ImportedSleepRequestDTO(
                minutes: max(0, min(1440, minutes)),
                source: source.map { String($0.prefix(80)) },
                timezoneOffsetMinutes: offset
            )
        )
        let fresh = WellnessDay(dto: dto)
        await store.saveDay(fresh, userId: userId)
        return await store.applyPending(userId: userId, onto: fresh, isOffline: false)
    }

    public func deleteImportedHealth() async throws -> Int {
        let dto: DeletedResponseDTO = try await client.delete("/wellness/imported-health")
        return dto.count ?? 0
    }

    public func undoEntry(clientId: String) async throws -> WellnessDay {
        let userId = await userIdProvider()
        let dayStr = AppDateFormatting.isoDay()

        if await store.removePending(clientId: clientId, userId: userId) {
            let base = await store.loadDay(userId: userId, day: dayStr) ?? WellnessDay(date: dayStr)
            let merged = await store.applyPending(userId: userId, onto: base, isOffline: base.isOffline)
            onPendingCountChanged(merged.pendingSyncCount)
            return merged
        }

        let offset = AppDateFormatting.currentTimezoneOffsetMinutes()
        let dto: WellnessDayDTO = try await client.delete(
            "/wellness/log/\(clientId)",
            query: [URLQueryItem(name: "timezone_offset_minutes", value: "\(offset)")]
        )
        let fresh = WellnessDay(dto: dto)
        await store.saveDay(fresh, userId: userId)
        let merged = await store.applyPending(userId: userId, onto: fresh, isOffline: false)
        onPendingCountChanged(merged.pendingSyncCount)
        return merged
    }

    public func flushPending() async {
        let userId = await userIdProvider()
        let pending = await store.loadPending(userId: userId)
        guard !pending.isEmpty else {
            onPendingCountChanged(0)
            return
        }

        var remaining: [WellnessLogRequestDTO] = []
        for item in pending {
            do {
                let dto: WellnessDayDTO = try await client.post("/wellness/log", body: item)
                await store.saveDay(WellnessDay(dto: dto), userId: userId)
            } catch {
                remaining.append(item)
            }
        }
        await store.savePending(remaining, userId: userId)
        onPendingCountChanged(remaining.count)
    }

    public func clearLocal() async {
        let userId = await userIdProvider()
        await store.clearAll(userId: userId)
        onPendingCountChanged(0)
    }

    private func enqueueAndSync(
        type: String,
        value: Int,
        label: String?,
        note: String?,
        clientId: String
    ) async throws -> WellnessDay {
        let userId = await userIdProvider()
        let dayStr = AppDateFormatting.isoDay()
        let offset = AppDateFormatting.currentTimezoneOffsetMinutes()
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime]

        let request = WellnessLogRequestDTO(
            clientId: clientId,
            type: type,
            value: value,
            label: label,
            note: note,
            occurredAt: iso.string(from: Date()),
            timezoneOffsetMinutes: offset
        )

        await store.enqueue(request, userId: userId)

        do {
            let dto: WellnessDayDTO = try await client.post("/wellness/log", body: request)
            _ = await store.removePending(clientId: clientId, userId: userId)
            let fresh = WellnessDay(dto: dto)
            await store.saveDay(fresh, userId: userId)
            let merged = await store.applyPending(userId: userId, onto: fresh, isOffline: false)
            onPendingCountChanged(merged.pendingSyncCount)
            return merged
        } catch let err as APIError where err.isUnauthorized {
            throw err
        } catch {
            // Keep in outbox and return optimistic state
            let base = await store.loadDay(userId: userId, day: dayStr) ?? WellnessDay(date: dayStr, isOffline: true)
            let merged = await store.applyPending(userId: userId, onto: base, isOffline: true)
            onPendingCountChanged(merged.pendingSyncCount)
            return merged
        }
    }
}
