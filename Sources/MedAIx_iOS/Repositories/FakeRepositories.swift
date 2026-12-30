import Foundation

public actor FakeProfileRepository: ProfileRepository {
    private var profile: PatientProfile = PatientProfile(
        id: 1,
        name: "Alex Rivera",
        email: "alex@medaix.demo",
        dateOfBirth: "1992-05-14",
        age: 34,
        sexAtBirth: "female",
        consent: ProfileConsentDTO(terms: true, healthData: true, version: "2026-10", acceptedAt: "2026-10-01T09:00:00"),
        conditions: "Thyroid",
        allergies: "Penicillin",
        takesMedicines: true,
        medications: "Levothyroxine 50 mcg",
        pregnancyStatus: "no",
        prostateUrinaryIssue: nil,
        firstGoal: "reports",
        heightCm: 168,
        weightKg: 64,
        onboardingComplete: true
    )

    public init() {}

    public func getProfile() async throws -> PatientProfile {
        profile
    }

    public func updateProfile(_ draft: ProfileDraft) async throws -> PatientProfile {
        profile = PatientProfile(
            id: profile.id,
            name: draft.name ?? profile.name,
            email: profile.email,
            dateOfBirth: draft.dateOfBirth ?? profile.dateOfBirth,
            age: profile.age,
            sexAtBirth: draft.sexAtBirth ?? profile.sexAtBirth,
            consent: draft.consentAccepted == true
                ? ProfileConsentDTO(terms: true, healthData: true, version: "2026-10", acceptedAt: ISO8601DateFormatter().string(from: Date()))
                : profile.consent,
            conditions: draft.conditions ?? profile.conditions,
            allergies: draft.allergies ?? profile.allergies,
            takesMedicines: draft.takesMedicines ?? profile.takesMedicines,
            medications: draft.medications ?? profile.medications,
            pregnancyStatus: draft.pregnancyStatus ?? profile.pregnancyStatus,
            prostateUrinaryIssue: draft.prostateUrinaryIssue ?? profile.prostateUrinaryIssue,
            firstGoal: draft.firstGoal ?? profile.firstGoal,
            heightCm: draft.heightCm ?? profile.heightCm,
            weightKg: draft.weightKg ?? profile.weightKg,
            onboardingComplete: true
        )
        return profile
    }

    public func deleteHealthData() async throws {
        profile = PatientProfile(
            id: profile.id,
            name: profile.name,
            email: profile.email,
            onboardingComplete: false
        )
    }

    public func deleteAccount() async throws {
        try await deleteHealthData()
    }
}

public actor FakeReportsRepository: ReportsRepository {
    private var reports: [LabReport]

    public init() {
        let now = Date()
        let cal = Calendar.current
        let d1 = cal.date(byAdding: .day, value: -5, to: now) ?? now
        let d2 = cal.date(byAdding: .day, value: -45, to: now) ?? now
        let d3 = cal.date(byAdding: .day, value: -110, to: now) ?? now

        self.reports = [
            LabReport(
                id: 103,
                title: "Metabolic & HbA1c Panel",
                dateLabel: AppDateFormatting.displayDate(from: AppDateFormatting.isoDay(from: d1)),
                date: d1,
                dateSource: "report",
                status: .warn,
                statusText: "2 need attention",
                attentionCount: 2,
                valuesRead: 6,
                summary: "Your average blood sugar (HbA1c) and fasting glucose are slightly above the usual target range. Kidney function and electrolytes are comfortably in range.",
                values: [
                    ReportValue(name: "HbA1c", value: "6.2 %", status: .warn, statusText: "Slightly high", explanation: "Shows your 3-month average blood sugar. Slightly above the typical 4.0–5.6 % range.", rangeLabel: "4.0–5.6 %"),
                    ReportValue(name: "Fasting glucose", value: "108 mg/dL", status: .warn, statusText: "Slightly high", explanation: "Blood sugar measured after fasting. Slightly above 70–99 mg/dL.", rangeLabel: "70–99 mg/dL"),
                    ReportValue(name: "Creatinine", value: "0.82 mg/dL", status: .ok, statusText: "In range", explanation: "A kidney filtration marker within the expected range.", rangeLabel: "0.60–1.10 mg/dL"),
                    ReportValue(name: "eGFR", value: "96 mL/min", status: .ok, statusText: "In range", explanation: "Estimated kidney filtering rate is healthy.", rangeLabel: "> 60 mL/min"),
                    ReportValue(name: "Sodium", value: "140 mmol/L", status: .ok, statusText: "In range", explanation: "Electrolyte balance is normal.", rangeLabel: "136–145 mmol/L"),
                    ReportValue(name: "Potassium", value: "4.2 mmol/L", status: .ok, statusText: "In range", explanation: "Electrolyte balance is normal.", rangeLabel: "3.5–5.1 mmol/L"),
                ],
                originalText: "COMPREHENSIVE METABOLIC PANEL\nHbA1c: 6.2 % (Ref 4.0-5.6)\nFasting Glucose: 108 mg/dL (Ref 70-99)\nCreatinine: 0.82 mg/dL (Ref 0.60-1.10)\neGFR: 96 mL/min\nSodium: 140 mmol/L\nPotassium: 4.2 mmol/L",
                simplifiedText: "Your average blood sugar (HbA1c) is 6.2%, slightly above the usual 4.0–5.6% range. Fasting glucose is 108 mg/dL. Kidney filtration and electrolytes are in range.",
                confidence: 94.2,
                termsSimplified: 6,
                hasSimplified: true,
                statusCode: "attention"
            ),
            LabReport(
                id: 102,
                title: "Lipid Panel",
                dateLabel: AppDateFormatting.displayDate(from: AppDateFormatting.isoDay(from: d2)),
                date: d2,
                dateSource: "report",
                status: .ok,
                statusText: "All in range",
                attentionCount: 0,
                valuesRead: 4,
                summary: "All four cholesterol and triglyceride measurements are within typical reference ranges.",
                values: [
                    ReportValue(name: "Total cholesterol", value: "184 mg/dL", status: .ok, statusText: "In range", explanation: "Overall cholesterol level is within the desirable range.", rangeLabel: "< 200 mg/dL"),
                    ReportValue(name: "LDL cholesterol", value: "96 mg/dL", status: .ok, statusText: "In range", explanation: "Often called 'bad' cholesterol; under 100 mg/dL is optimal.", rangeLabel: "< 100 mg/dL"),
                    ReportValue(name: "HDL cholesterol", value: "62 mg/dL", status: .ok, statusText: "In range", explanation: "Protective cholesterol level is healthy.", rangeLabel: "> 50 mg/dL"),
                    ReportValue(name: "Triglycerides", value: "112 mg/dL", status: .ok, statusText: "In range", explanation: "Blood fats are within normal range.", rangeLabel: "< 150 mg/dL"),
                ],
                originalText: "LIPID PANEL\nTotal Cholesterol: 184 mg/dL\nLDL: 96 mg/dL\nHDL: 62 mg/dL\nTriglycerides: 112 mg/dL",
                simplifiedText: "Your cholesterol and triglyceride results are all within typical reference ranges.",
                confidence: 91.8,
                termsSimplified: 4,
                hasSimplified: true,
                statusCode: "in_range"
            ),
            LabReport(
                id: 101,
                title: "Complete Blood Count",
                dateLabel: AppDateFormatting.displayDate(from: AppDateFormatting.isoDay(from: d3)),
                date: d3,
                dateSource: "report",
                status: .ok,
                statusText: "All in range",
                attentionCount: 0,
                valuesRead: 4,
                summary: "Red blood cells, hemoglobin, white blood cells, and platelets are all within expected ranges.",
                values: [
                    ReportValue(name: "Hemoglobin", value: "13.4 g/dL", status: .ok, statusText: "In range", explanation: "Oxygen-carrying protein in red blood cells.", rangeLabel: "12.0–15.5 g/dL"),
                    ReportValue(name: "WBC", value: "6.4 x10^3/uL", status: .ok, statusText: "In range", explanation: "White blood cell count is normal.", rangeLabel: "4.0–11.0 x10^3/uL"),
                    ReportValue(name: "Platelets", value: "248 x10^3/uL", status: .ok, statusText: "In range", explanation: "Blood clotting cells are within normal range.", rangeLabel: "150–400 x10^3/uL"),
                ],
                originalText: "COMPLETE BLOOD COUNT\nHemoglobin: 13.4 g/dL\nWBC: 6.4 x10^3/uL\nPlatelets: 248 x10^3/uL",
                simplifiedText: "Your blood count values are all within expected ranges.",
                confidence: 89.0,
                termsSimplified: 3,
                hasSimplified: true,
                statusCode: "in_range"
            ),
        ]
    }

    public func listReports() async throws -> [LabReport] {
        reports
    }

    public func getReport(id: Int) async throws -> LabReport {
        if let found = reports.first(where: { $0.id == id }) {
            return found
        }
        throw APIError.notFound("Report not found.")
    }

    public func renameReport(id: Int, title: String) async throws -> String {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let idx = reports.firstIndex(where: { $0.id == id }) else {
            throw APIError.notFound("Report not found.")
        }
        let r = reports[idx]
        reports[idx] = LabReport(
            id: r.id,
            title: trimmed,
            dateLabel: r.dateLabel,
            date: r.date,
            dateSource: r.dateSource,
            status: r.status,
            statusText: r.statusText,
            attentionCount: r.attentionCount,
            valuesRead: r.valuesRead,
            summary: r.summary,
            values: r.values,
            originalText: r.originalText,
            simplifiedText: r.simplifiedText,
            confidence: r.confidence,
            termsSimplified: r.termsSimplified,
            matchedTerms: r.matchedTerms,
            reasoningFactors: r.reasoningFactors,
            dataProvenance: r.dataProvenance,
            hasSimplified: r.hasSimplified,
            parseNote: r.parseNote,
            statusCode: r.statusCode,
            duplicate: r.duplicate
        )
        return trimmed
    }

    public func uploadAndExplain(
        fileData: Data,
        filename: String,
        mimeType: String,
        uploadId: String,
        onPhase: @Sendable (UploadPhase) -> Void
    ) async throws -> LabReport {
        onPhase(.uploading)
        try await Task.sleep(for: .milliseconds(450))
        onPhase(.reading)
        try await Task.sleep(for: .milliseconds(450))
        onPhase(.explaining)
        try await Task.sleep(for: .milliseconds(450))

        let newId = (reports.map(\.id).max() ?? 100) + 1
        let today = Date()
        let report = LabReport(
            id: newId,
            title: "Uploaded Lab Report (\(filename))",
            dateLabel: AppDateFormatting.displayDate(from: AppDateFormatting.isoDay(from: today)),
            date: today,
            dateSource: "upload",
            status: .ok,
            statusText: "All in range",
            attentionCount: 0,
            valuesRead: 2,
            summary: "Demo upload succeeded. Hemoglobin and fasting glucose are within typical ranges.",
            values: [
                ReportValue(name: "Hemoglobin", value: "13.6 g/dL", status: .ok, statusText: "In range", explanation: "Oxygen-carrying protein in red blood cells.", rangeLabel: "12.0–15.5 g/dL"),
                ReportValue(name: "Fasting glucose", value: "94 mg/dL", status: .ok, statusText: "In range", explanation: "Blood sugar is within the typical fasting range.", rangeLabel: "70–99 mg/dL"),
            ],
            originalText: "DEMO OCR TEXT\nHemoglobin: 13.6 g/dL\nFasting Glucose: 94 mg/dL",
            simplifiedText: "Your uploaded demo values are within normal ranges.",
            confidence: 95.0,
            termsSimplified: 2,
            hasSimplified: true,
            statusCode: "in_range"
        )
        reports.insert(report, at: 0)
        return report
    }
}

public actor FakeInsightsRepository: InsightsRepository {
    public init() {}

    public func invalidateCache() async {}

    public func getTrendOverview(forceRefresh: Bool) async throws -> TrendOverview {
        let cal = Calendar.current
        let now = Date()
        let d1 = cal.date(byAdding: .day, value: -120, to: now) ?? now
        let d2 = cal.date(byAdding: .day, value: -60, to: now) ?? now
        let d3 = cal.date(byAdding: .day, value: -5, to: now) ?? now

        let hba1cPoints = [
            TrendPoint(id: "hb1", reportId: 101, date: d1, dateLabel: AppDateFormatting.displayDate(from: AppDateFormatting.isoDay(from: d1)), value: 5.5, rawValue: "5.5", status: .ok, severity: "normal"),
            TrendPoint(id: "hb2", reportId: 102, date: d2, dateLabel: AppDateFormatting.displayDate(from: AppDateFormatting.isoDay(from: d2)), value: 5.9, rawValue: "5.9", status: .warn, severity: "slightly_high"),
            TrendPoint(id: "hb3", reportId: 103, date: d3, dateLabel: AppDateFormatting.displayDate(from: AppDateFormatting.isoDay(from: d3)), value: 6.2, rawValue: "6.2", status: .warn, severity: "slightly_high"),
        ]
        let hba1cSeries = TrendSeries(
            marker: "HbA1c",
            unit: "%",
            points: hba1cPoints,
            low: 4.0,
            high: 5.6,
            rangeLabel: "Normal range 4.0–5.6 %",
            alertTitle: "HbA1c has risen across 3 reports",
            alertBody: "5.5 % to 6.2 % over the last 4 months. Worth raising at your next visit.",
            alertLevel: .warn
        )

        let glucosePoints = [
            TrendPoint(id: "gl1", reportId: 101, date: d1, dateLabel: AppDateFormatting.displayDate(from: AppDateFormatting.isoDay(from: d1)), value: 92, rawValue: "92", status: .ok, severity: "normal"),
            TrendPoint(id: "gl2", reportId: 102, date: d2, dateLabel: AppDateFormatting.displayDate(from: AppDateFormatting.isoDay(from: d2)), value: 101, rawValue: "101", status: .warn, severity: "slightly_high"),
            TrendPoint(id: "gl3", reportId: 103, date: d3, dateLabel: AppDateFormatting.displayDate(from: AppDateFormatting.isoDay(from: d3)), value: 108, rawValue: "108", status: .warn, severity: "slightly_high"),
        ]
        let glucoseSeries = TrendSeries(
            marker: "Fasting glucose",
            unit: "mg/dL",
            points: glucosePoints,
            low: 70,
            high: 99,
            rangeLabel: "Normal range 70–99 mg/dL",
            alertTitle: "Fasting glucose is slightly above range",
            alertBody: "Latest reading is 108 mg/dL (normal 70–99 mg/dL).",
            alertLevel: .warn
        )

        let ldlPoints = [
            TrendPoint(id: "ld1", reportId: 101, date: d1, dateLabel: AppDateFormatting.displayDate(from: AppDateFormatting.isoDay(from: d1)), value: 106, rawValue: "106", status: .warn, severity: "slightly_high"),
            TrendPoint(id: "ld2", reportId: 102, date: d2, dateLabel: AppDateFormatting.displayDate(from: AppDateFormatting.isoDay(from: d2)), value: 96, rawValue: "96", status: .ok, severity: "normal"),
        ]
        let ldlSeries = TrendSeries(
            marker: "LDL cholesterol",
            unit: "mg/dL",
            points: ldlPoints,
            low: nil,
            high: 100,
            rangeLabel: "Target < 100 mg/dL"
        )

        return TrendOverview(
            reportsCount: 3,
            needsReports: false,
            insight: TrendInsight(
                marker: "HbA1c",
                title: "Your HbA1c has risen across 3 reports",
                body: "5.5 % to 6.2 % across recent panels. Worth raising with your doctor."
            ),
            trends: [
                MarkerTrend(marker: "HbA1c", unit: "%", focus: true, direction: .rising, latestStatus: .warn, pointCount: 3, series: hba1cSeries),
                MarkerTrend(marker: "Fasting glucose", unit: "mg/dL", focus: true, direction: .rising, latestStatus: .warn, pointCount: 3, series: glucoseSeries),
                MarkerTrend(marker: "LDL cholesterol", unit: "mg/dL", focus: false, direction: .falling, latestStatus: .ok, pointCount: 2, series: ldlSeries),
            ]
        )
    }

    public func getTrendSeries(marker: String) async throws -> TrendSeries? {
        let overview = try await getTrendOverview(forceRefresh: false)
        return overview.trends.first { $0.marker.caseInsensitiveCompare(marker) == .orderedSame }?.series
    }
}

public actor FakeWellnessRepository: WellnessRepository {
    private var entries: [String: (type: String, value: Int, label: String?, note: String?)] = [:]
    private var todayState: WellnessDay

    public init() {
        self.todayState = WellnessDay(
            date: AppDateFormatting.isoDay(),
            waterMl: 1250,
            waterGoalMl: 2000,
            waterGoalNote: "A starting estimate based on your saved weight.",
            steps: 4200,
            stepGoal: 6000,
            stepGoalNote: "A general starting goal.",
            exerciseLabel: "Walk",
            exerciseMinutes: 10,
            checkIn: WellnessCheckInDTO(score: 4, note: "Steady energy today"),
            sleepMinutes: 450,
            dailyTip: "A 10-minute walk after meals helps smooth blood sugar spikes."
        )
    }

    public func today() async throws -> WellnessDay { todayState }

    public func week() async throws -> [WellnessDay] {
        let cal = Calendar.current
        let now = Date()
        return (0..<7).reversed().map { offset in
            if offset == 0 { return todayState }
            let day = cal.date(byAdding: .day, value: -offset, to: now) ?? now
            let water = [1500, 2000, 1750, 2000, 1250, 2000][offset % 6]
            let steps = [5200, 6400, 4800, 7100, 3900, 6100][offset % 6]
            let ex = [15, 25, 10, 30, 0, 20][offset % 6]
            return WellnessDay(
                date: AppDateFormatting.isoDay(from: day),
                waterMl: water,
                waterGoalMl: 2000,
                steps: steps,
                stepGoal: 6000,
                exerciseLabel: ex > 0 ? "Walk" : nil,
                exerciseMinutes: ex,
                checkIn: offset % 2 == 0 ? WellnessCheckInDTO(score: 4, note: nil) : nil,
                sleepMinutes: 440
            )
        }
    }

    public func logWater(ml: Int, clientId: String) async throws -> WellnessDay {
        entries[clientId] = ("water", ml, nil, nil)
        todayState = copyToday(waterMl: min(6000, todayState.waterMl + ml))
        return todayState
    }

    public func logSteps(count: Int, clientId: String) async throws -> WellnessDay {
        entries[clientId] = ("steps", count, nil, nil)
        todayState = copyToday(steps: min(100000, todayState.steps + count))
        return todayState
    }

    public func logExercise(label: String, minutes: Int, clientId: String) async throws -> WellnessDay {
        entries[clientId] = ("exercise", minutes, label, nil)
        todayState = copyToday(exerciseLabel: label, exerciseMinutes: min(480, todayState.exerciseMinutes + minutes))
        return todayState
    }

    public func logCheckIn(score: Int, note: String?, clientId: String) async throws -> WellnessDay {
        entries[clientId] = ("checkin", score, nil, note)
        todayState = copyToday(checkIn: WellnessCheckInDTO(score: score, note: note))
        return todayState
    }

    public func logSleep(minutes: Int, clientId: String) async throws -> WellnessDay {
        entries[clientId] = ("sleep", minutes, nil, nil)
        todayState = copyToday(sleepMinutes: minutes)
        return todayState
    }

    public func replaceImportedSteps(day: String, steps: Int) async throws -> WellnessDay {
        todayState = copyToday(steps: steps)
        return todayState
    }

    public func replaceImportedSleep(day: String, minutes: Int, source: String?) async throws -> WellnessDay {
        todayState = copyToday(sleepMinutes: minutes)
        return todayState
    }

    public func deleteImportedHealth() async throws -> Int {
        todayState = copyToday(steps: 0, sleepMinutes: nil)
        return 1
    }

    public func undoEntry(clientId: String) async throws -> WellnessDay {
        guard let removed = entries.removeValue(forKey: clientId) else { return todayState }
        switch removed.type {
        case "water":
            todayState = copyToday(waterMl: max(0, todayState.waterMl - removed.value))
        case "steps":
            todayState = copyToday(steps: max(0, todayState.steps - removed.value))
        case "exercise":
            todayState = copyToday(exerciseMinutes: max(0, todayState.exerciseMinutes - removed.value))
        default:
            break
        }
        return todayState
    }

    public func flushPending() async {}
    public func clearLocal() async { entries.removeAll() }

    private func copyToday(
        waterMl: Int? = nil,
        steps: Int? = nil,
        exerciseLabel: String? = nil,
        exerciseMinutes: Int? = nil,
        checkIn: WellnessCheckInDTO? = nil,
        sleepMinutes: Int? = nil
    ) -> WellnessDay {
        WellnessDay(
            date: todayState.date,
            waterMl: waterMl ?? todayState.waterMl,
            waterGoalMl: todayState.waterGoalMl,
            waterGoalNote: todayState.waterGoalNote,
            steps: steps ?? todayState.steps,
            stepGoal: todayState.stepGoal,
            stepGoalNote: todayState.stepGoalNote,
            exerciseLabel: exerciseLabel ?? todayState.exerciseLabel,
            exerciseMinutes: exerciseMinutes ?? todayState.exerciseMinutes,
            checkIn: checkIn ?? todayState.checkIn,
            sleepMinutes: sleepMinutes ?? todayState.sleepMinutes,
            dailyTip: todayState.dailyTip
        )
    }
}
