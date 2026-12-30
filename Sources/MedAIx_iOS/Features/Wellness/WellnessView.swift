import SwiftUI

public struct WellnessView: View {
    @Environment(\.appPalette) private var palette

    private let container: AppContainer

    private enum ActiveSheet: Identifiable {
        case water
        case steps
        case movement
        case sleep
        case dayDetail(WellnessDay)

        var id: String {
            switch self {
            case .water: "water"
            case .steps: "steps"
            case .movement: "movement"
            case .sleep: "sleep"
            case .dayDetail(let d): "day-\(d.date)"
            }
        }
    }

    @State private var today: WellnessDay?
    @State private var weekDays: [WellnessDay] = []
    @State private var isLoading = true
    @State private var activeSheet: ActiveSheet?
    @State private var checkInScore: Int = 0
    @State private var checkInNote: String = ""

    private let moodLabels = [
        (1, "Very low"),
        (2, "Low"),
        (3, "Okay"),
        (4, "Good"),
        (5, "Great"),
    ]

    public init(container: AppContainer) {
        self.container = container
    }

    private var isFastingToday: Bool {
        _ = container.fastingStore.todayVersion
        return container.fastingStore.isFasting()
    }

    public var body: some View {
        AppScreen(onRefresh: { await load() }) {
            ScreenHeader(title: "Wellness", subtitle: "Daily habits & check-in")

            if isLoading && today == nil {
                VStack(spacing: AppSpace.cardGap) {
                    SkeletonCard()
                    SkeletonCard()
                }
            } else if let day = today {
                VStack(alignment: .leading, spacing: AppSpace.cardGap) {
                    heroCard(day)

                    if !weekDays.isEmpty {
                        WellnessWeekStrip(days: weekDays, fastingStore: container.fastingStore) { selected in
                            activeSheet = .dayDetail(selected)
                        }
                    }

                    if container.fastingStore.isModeEnabled {
                        fastingCard
                    }

                    waterCard(day)
                    stepsCard(day)
                    movementCard(day)
                    checkInCard(day)
                    sleepCard(day)

                    if !isFastingToday {
                        AppCard(depth: .calm) {
                            VStack(alignment: .leading, spacing: AppSpace.xs) {
                                CardTag(systemImage: "lightbulb.fill", text: "Daily tip", color: palette.primary)
                                Text(day.dailyTip)
                                    .font(AppTypography.body)
                                    .foregroundStyle(palette.muted)
                            }
                        }
                    }
                }
            }

            AppDisclaimer()
        }
        .task {
            await load()
        }
        .sheet(item: $activeSheet) { sheet in
            Group {
                switch sheet {
                case .water:
                    CustomWaterSheet { ml in Task { await logWater(ml) } }
                case .steps:
                    CustomStepsSheet { steps in Task { await logSteps(steps) } }
                case .movement:
                    CustomMovementSheet { label, min in Task { await logMovement(label: label, minutes: min) } }
                case .sleep:
                    CustomSleepSheet { min in Task { await logSleep(minutes: min) } }
                case .dayDetail(let selected):
                    WellnessDaySheet(day: selected, isFasting: container.fastingStore.isFasting(day: selected.date))
                }
            }
            .environment(\.appPalette, palette)
        }
    }

    private func heroCard(_ day: WellnessDay) -> some View {
        AppCard(depth: .raised) {
            HStack(spacing: AppSpace.xl) {
                if isFastingToday {
                    IconTile(systemImage: "moon.stars.fill", size: 64, iconSize: 28)
                    VStack(alignment: .leading, spacing: AppSpace.xs) {
                        Text("Fasting day")
                            .font(AppTypography.h2)
                            .foregroundStyle(palette.text)
                        Text("Daily goals are paused today. Log water before dawn or after sunset at your own pace.")
                            .font(AppTypography.small)
                            .foregroundStyle(palette.muted)
                    }
                } else {
                    ScoreRing(
                        progress: Double(day.habitScore) / 100.0,
                        size: AppSize.habitRing,
                        lineWidth: AppSize.habitRingStroke,
                        tint: day.habitScore >= 100 ? palette.ok : palette.primary,
                        centerText: "\(day.habitScore)"
                    )

                    VStack(alignment: .leading, spacing: AppSpace.xs) {
                        Text("Habit score")
                            .font(AppTypography.h2)
                            .foregroundStyle(palette.text)
                        Text(day.nextStep)
                            .font(AppTypography.small)
                            .foregroundStyle(palette.muted)
                    }
                }
            }
        }
    }

    private var fastingCard: some View {
        let binding = Binding<Bool>(
            get: { isFastingToday },
            set: { container.fastingStore.setFasting($0) }
        )

        return AppCard(depth: .calm) {
            VStack(alignment: .leading, spacing: AppSpace.md) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Fasting today")
                            .font(AppTypography.h3)
                            .foregroundStyle(palette.text)
                        Text("Window \(container.fastingStore.startTime)–\(container.fastingStore.endTime)")
                            .font(AppTypography.small)
                            .foregroundStyle(palette.muted)
                    }
                    Spacer()
                    AppSwitch(isOn: binding, accessibilityLabel: "Fasting today")
                }

                if isFastingToday {
                    HStack(spacing: AppSpace.md) {
                        ForEach(FastingWaterBucket.allCases, id: \.self) { bucket in
                            let ml = container.fastingStore.waterInBucket(bucket)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(bucket.title)
                                    .font(AppTypography.navLabel)
                                    .foregroundStyle(palette.muted)
                                Text("\(ml) ml")
                                    .font(AppTypography.smallSemibold)
                                    .foregroundStyle(palette.text)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                }
            }
        }
    }

    private func waterCard(_ day: WellnessDay) -> some View {
        let accent = palette.accent(.water)
        return AppCard(depth: .calm, accent: .water) {
            VStack(alignment: .leading, spacing: AppSpace.md) {
                HStack {
                    Label("Water", systemImage: "drop.fill")
                        .font(AppTypography.h3)
                        .foregroundStyle(accent.ink)
                    Spacer()
                    Text(day.waterGoalMl.map { "\(day.waterMl) / \($0) ml" } ?? "\(day.waterMl) ml")
                        .font(AppTypography.bodySemibold)
                        .foregroundStyle(accent.ink)
                }

                if !isFastingToday, day.waterGoalMl != nil {
                    ProgressBar(progress: day.waterProgress, tint: accent.ink)
                } else if day.waterGoalMl == nil {
                    Text(day.waterGoalNote)
                        .font(AppTypography.small)
                        .foregroundStyle(palette.muted)
                }

                HStack(spacing: AppSpace.chipGap) {
                    AppChip("+250 ml") { Task { await logWater(250) } }
                    AppChip("+500 ml") { Task { await logWater(500) } }
                    AppChip("Custom…") { activeSheet = .water }
                }
            }
        }
    }

    private func stepsCard(_ day: WellnessDay) -> some View {
        let accent = palette.accent(.steps)
        return AppCard(depth: .calm, accent: .steps) {
            VStack(alignment: .leading, spacing: AppSpace.md) {
                HStack {
                    Label("Steps", systemImage: "figure.walk")
                        .font(AppTypography.h3)
                        .foregroundStyle(accent.ink)
                    Spacer()
                    Text("\(day.steps.formatted()) / \(day.stepGoal.formatted())")
                        .font(AppTypography.bodySemibold)
                        .foregroundStyle(accent.ink)
                }

                if !isFastingToday {
                    ProgressBar(progress: day.stepProgress, tint: accent.ink)
                }

                HStack(spacing: AppSpace.chipGap) {
                    AppChip("+1,000") { Task { await logSteps(1000) } }
                    AppChip("+500") { Task { await logSteps(500) } }
                    AppChip("Custom…") { activeSheet = .steps }
                }
            }
        }
    }

    private func movementCard(_ day: WellnessDay) -> some View {
        let accent = palette.accent(.movement)
        return AppCard(depth: .calm, accent: .movement) {
            VStack(alignment: .leading, spacing: AppSpace.md) {
                HStack {
                    Label("Movement", systemImage: "flame.fill")
                        .font(AppTypography.h3)
                        .foregroundStyle(accent.ink)
                    Spacer()
                    Text("\(day.exerciseMinutes) min")
                        .font(AppTypography.bodySemibold)
                        .foregroundStyle(accent.ink)
                }

                if !isFastingToday {
                    ProgressBar(progress: day.movementProgress, tint: accent.ink)
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: AppSpace.chipGap) {
                        AppChip("Walk 10 min") { Task { await logMovement(label: "Walk", minutes: 10) } }
                        AppChip("Stretch 10 min") { Task { await logMovement(label: "Stretch", minutes: 10) } }
                        AppChip("Other…") { activeSheet = .movement }
                    }
                }
            }
        }
    }

    private func checkInCard(_ day: WellnessDay) -> some View {
        let accent = palette.accent(.note)
        return AppCard(depth: .calm, accent: .note) {
            VStack(alignment: .leading, spacing: AppSpace.md) {
                Label("Daily check-in", systemImage: "face.smiling")
                    .font(AppTypography.h3)
                    .foregroundStyle(accent.ink)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: AppSpace.chipGap) {
                        ForEach(moodLabels, id: \.0) { score, label in
                            AppChip(label, selected: checkInScore == score) {
                                checkInScore = score
                            }
                        }
                    }
                }

                if checkInScore == 1 {
                    Text("Tough days happen. Consider reaching out to someone you trust or a healthcare professional if low mood persists.")
                        .font(AppTypography.small)
                        .foregroundStyle(accent.ink)
                }

                AppTextField(
                    label: "Private note (optional, max 200 chars)",
                    placeholder: "How are you feeling today?",
                    text: Binding(
                        get: { checkInNote },
                        set: { checkInNote = String($0.prefix(200)) }
                    )
                )

                PrimaryButton("Save check-in", compact: true) {
                    Task { await saveCheckIn() }
                }
                .disabled(!(1...5).contains(checkInScore))
            }
        }
    }

    private func sleepCard(_ day: WellnessDay) -> some View {
        AppCard(depth: .calm) {
            VStack(alignment: .leading, spacing: AppSpace.md) {
                HStack {
                    Label("Sleep", systemImage: "bed.double.fill")
                        .font(AppTypography.h3)
                        .foregroundStyle(palette.text)
                    Spacer()
                    Text(day.sleepMinutes.map { String(format: "%.1f h", Double($0) / 60.0) } ?? "Not logged")
                        .font(AppTypography.bodySemibold)
                        .foregroundStyle(palette.muted)
                }

                HStack(spacing: AppSpace.chipGap) {
                    AppChip("6 h") { Task { await logSleep(minutes: 360) } }
                    AppChip("7 h") { Task { await logSleep(minutes: 420) } }
                    AppChip("8 h") { Task { await logSleep(minutes: 480) } }
                    AppChip("Custom…") { activeSheet = .sleep }
                }
            }
        }
    }

    private func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            async let todayTask = container.wellnessRepository.today()
            async let weekTask = container.wellnessRepository.week()
            let fetchedToday = try await todayTask
            today = fetchedToday
            container.widgetSnapshotStore.saveSnapshot(
                day: fetchedToday,
                userId: container.auth.currentUserId,
                sourceLabel: container.healthKit.isConnected ? "Apple Health" : ""
            )
            if let existing = fetchedToday.checkIn {
                checkInScore = existing.score
                checkInNote = existing.note ?? ""
            }
            weekDays = (try? await weekTask) ?? []
        } catch let err as APIError where err.isUnauthorized {
            container.auth.expireSession()
        } catch {
            container.toast.show(error.localizedDescription)
        }
    }

    private func logWater(_ ml: Int) async {
        let clientId = "ios-water-\(UUID().uuidString)"
        do {
            let updated = try await container.wellnessRepository.logWater(ml: ml, clientId: clientId)
            container.fastingStore.recordWater(ml: ml)
            applyUpdate(updated)
            container.toast.show("Added \(ml) ml water", actionLabel: "Undo", duration: 5.0) {
                Task { await undo(clientId: clientId, waterRollback: ml) }
            }
        } catch {
            container.toast.show(error.localizedDescription)
        }
    }

    private func logSteps(_ count: Int) async {
        let clientId = "ios-steps-\(UUID().uuidString)"
        do {
            let updated = try await container.wellnessRepository.logSteps(count: count, clientId: clientId)
            applyUpdate(updated)
            container.toast.show("Added \(count.formatted()) steps", actionLabel: "Undo", duration: 5.0) {
                Task { await undo(clientId: clientId) }
            }
        } catch {
            container.toast.show(error.localizedDescription)
        }
    }

    private func logMovement(label: String, minutes: Int) async {
        let clientId = "ios-move-\(UUID().uuidString)"
        do {
            let updated = try await container.wellnessRepository.logExercise(label: label, minutes: minutes, clientId: clientId)
            applyUpdate(updated)
            container.toast.show("Logged \(minutes) min \(label.lowercased())", actionLabel: "Undo", duration: 5.0) {
                Task { await undo(clientId: clientId) }
            }
        } catch {
            container.toast.show(error.localizedDescription)
        }
    }

    private func saveCheckIn() async {
        let clientId = "ios-checkin-\(UUID().uuidString)"
        let trimmed = checkInNote.trimmingCharacters(in: .whitespacesAndNewlines)
        do {
            let updated = try await container.wellnessRepository.logCheckIn(
                score: checkInScore,
                note: trimmed.isEmpty ? nil : trimmed,
                clientId: clientId
            )
            applyUpdate(updated)
            AppHaptics.shared.success()
            container.toast.show("Check-in saved.")
        } catch {
            container.toast.show(error.localizedDescription)
        }
    }

    private func logSleep(minutes: Int) async {
        let clientId = "ios-sleep-\(UUID().uuidString)"
        do {
            let updated = try await container.wellnessRepository.logSleep(minutes: minutes, clientId: clientId)
            applyUpdate(updated)
            container.toast.show("Sleep saved.")
        } catch {
            container.toast.show(error.localizedDescription)
        }
    }

    private func undo(clientId: String, waterRollback: Int = 0) async {
        do {
            let updated = try await container.wellnessRepository.undoEntry(clientId: clientId)
            if waterRollback > 0 {
                container.fastingStore.recordWater(ml: -waterRollback)
            }
            applyUpdate(updated)
            container.toast.show("Undone.")
        } catch {
            container.toast.show("Could not undo: \(error.localizedDescription)")
        }
    }

    private func applyUpdate(_ updated: WellnessDay) {
        today = updated
        if let idx = weekDays.firstIndex(where: { $0.date == updated.date }) {
            weekDays[idx] = updated
        }
        let uid = container.auth.currentUserId
        container.widgetSnapshotStore.saveSnapshot(
            day: updated,
            userId: uid,
            sourceLabel: container.healthKit.isConnected ? "Apple Health" : ""
        )
        container.celebrationStore.celebrateIfNeeded(goal: "water", met: updated.waterProgress >= 1.0, userId: uid)
        container.celebrationStore.celebrateIfNeeded(goal: "steps", met: updated.stepProgress >= 1.0, userId: uid)
        container.celebrationStore.celebrateIfNeeded(goal: "movement", met: updated.movementProgress >= 1.0, userId: uid)
    }
}
