import Foundation

// MARK: - Reports Domain Models

public struct ReportValue: Identifiable, Hashable, Sendable {
    public let id: String
    public let name: String
    public let value: String
    public let status: ValueStatus
    public let statusText: String
    public let explanation: String
    public let rangeLabel: String?
    public let unitCorrected: Bool

    public init(
        id: String = UUID().uuidString,
        name: String,
        value: String,
        status: ValueStatus,
        statusText: String,
        explanation: String,
        rangeLabel: String? = nil,
        unitCorrected: Bool = false
    ) {
        self.id = id
        self.name = name
        self.value = value
        self.status = status
        self.statusText = statusText
        self.explanation = explanation
        self.rangeLabel = rangeLabel
        self.unitCorrected = unitCorrected
    }
}

public struct LabReport: Identifiable, Hashable, Sendable {
    public let id: Int
    public let title: String
    public let dateLabel: String
    public let date: Date?
    public let dateSource: String
    public let status: ValueStatus
    public let statusText: String
    public let attentionCount: int
    public let valuesRead: Int?
    public let summary: String
    public let values: [ReportValue]
    public let originalText: String
    public let simplifiedText: String
    public let confidence: Double?
    public let termsSimplified: Int?
    public let matchedTerms: [MatchedTermDTO]
    public let reasoningFactors: [String]
    public let dataProvenance: DataProvenanceDTO?
    public let hasSimplified: Bool
    public let parseNote: String?
    public let statusCode: String?
    public let duplicate: Bool

    public typealias int = Int

    public var isLowConfidence: Bool {
        if let confidence { return confidence < 60.0 }
        return false
    }

    public init(
        id: Int,
        title: String,
        dateLabel: String,
        date: Date? = nil,
        dateSource: String = "upload",
        status: ValueStatus,
        statusText: String,
        attentionCount: Int = 0,
        valuesRead: Int? = nil,
        summary: String = "",
        values: [ReportValue] = [],
        originalText: String = "",
        simplifiedText: String = "",
        confidence: Double? = nil,
        termsSimplified: Int? = nil,
        matchedTerms: [MatchedTermDTO] = [],
        reasoningFactors: [String] = [],
        dataProvenance: DataProvenanceDTO? = nil,
        hasSimplified: Bool = false,
        parseNote: String? = nil,
        statusCode: String? = nil,
        duplicate: Bool = false
    ) {
        self.id = id
        self.title = title
        self.dateLabel = dateLabel
        self.date = date
        self.dateSource = dateSource
        self.status = status
        self.statusText = statusText
        self.attentionCount = attentionCount
        self.valuesRead = valuesRead
        self.summary = summary
        self.values = values
        self.originalText = originalText
        self.simplifiedText = simplifiedText
        self.confidence = confidence
        self.termsSimplified = termsSimplified
        self.matchedTerms = matchedTerms
        self.reasoningFactors = reasoningFactors
        self.dataProvenance = dataProvenance
        self.hasSimplified = hasSimplified
        self.parseNote = parseNote
        self.statusCode = statusCode
        self.duplicate = duplicate
    }
}

public enum UploadPhase: Sendable, Equatable {
    case uploading
    case reading
    case explaining
}

// MARK: - Profile Domain Models

public struct PatientProfile: Equatable, Sendable {
    public let id: Int?
    public let name: String?
    public let email: String?
    public let dateOfBirth: String?
    public let age: Int?
    public let sexAtBirth: String?
    public let consent: ProfileConsentDTO?
    public let conditions: String
    public let allergies: String
    public let takesMedicines: Bool?
    public let medications: String
    public let pregnancyStatus: String?
    public let prostateUrinaryIssue: String?
    public let firstGoal: String?
    public let heightCm: Double?
    public let weightKg: Double?
    public let onboardingComplete: Bool

    public init(
        id: Int? = nil,
        name: String? = nil,
        email: String? = nil,
        dateOfBirth: String? = nil,
        age: Int? = nil,
        sexAtBirth: String? = nil,
        consent: ProfileConsentDTO? = nil,
        conditions: String = "",
        allergies: String = "",
        takesMedicines: Bool? = nil,
        medications: String = "",
        pregnancyStatus: String? = nil,
        prostateUrinaryIssue: String? = nil,
        firstGoal: String? = nil,
        heightCm: Double? = nil,
        weightKg: Double? = nil,
        onboardingComplete: Bool = false
    ) {
        self.id = id
        self.name = name
        self.email = email
        self.dateOfBirth = dateOfBirth
        self.age = age
        self.sexAtBirth = sexAtBirth
        self.consent = consent
        self.conditions = conditions
        self.allergies = allergies
        self.takesMedicines = takesMedicines
        self.medications = medications
        self.pregnancyStatus = pregnancyStatus
        self.prostateUrinaryIssue = prostateUrinaryIssue
        self.firstGoal = firstGoal
        self.heightCm = heightCm
        self.weightKg = weightKg
        self.onboardingComplete = onboardingComplete
    }

    public init(dto: ProfileDTO) {
        self.id = dto.id
        self.name = dto.name
        self.email = dto.email
        self.dateOfBirth = dto.dateOfBirth
        self.age = dto.age
        self.sexAtBirth = dto.sexAtBirth
        self.consent = dto.consent
        self.conditions = dto.conditions ?? ""
        self.allergies = dto.allergies ?? ""
        self.takesMedicines = dto.takesMedicines
        self.medications = dto.medications ?? ""
        self.pregnancyStatus = dto.pregnancyStatus
        self.prostateUrinaryIssue = dto.prostateUrinaryIssue
        self.firstGoal = dto.firstGoal
        self.heightCm = dto.heightCm
        self.weightKg = dto.weightKg
        self.onboardingComplete = dto.onboardingComplete ?? false
    }
}

public struct ProfileDraft: Sendable {
    public var name: String?
    public var dateOfBirth: String?
    public var sexAtBirth: String?
    public var consentAccepted: Bool?
    public var conditions: String?
    public var allergies: String?
    public var takesMedicines: Bool?
    public var medications: String?
    public var pregnancyStatus: String?
    public var prostateUrinaryIssue: String?
    public var firstGoal: String?
    public var heightCm: Double?
    public var weightKg: Double?

    public init(
        name: String? = nil,
        dateOfBirth: String? = nil,
        sexAtBirth: String? = nil,
        consentAccepted: Bool? = nil,
        conditions: String? = nil,
        allergies: String? = nil,
        takesMedicines: Bool? = nil,
        medications: String? = nil,
        pregnancyStatus: String? = nil,
        prostateUrinaryIssue: String? = nil,
        firstGoal: String? = nil,
        heightCm: Double? = nil,
        weightKg: Double? = nil
    ) {
        self.name = name
        self.dateOfBirth = dateOfBirth
        self.sexAtBirth = sexAtBirth
        self.consentAccepted = consentAccepted
        self.conditions = conditions
        self.allergies = allergies
        self.takesMedicines = takesMedicines
        self.medications = medications
        self.pregnancyStatus = pregnancyStatus
        self.prostateUrinaryIssue = prostateUrinaryIssue
        self.firstGoal = firstGoal
        self.heightCm = heightCm
        self.weightKg = weightKg
    }

    public func toJSONDictionary() -> [String: Any] {
        var dict: [String: Any] = [:]
        if let name { dict["name"] = name }
        if let dateOfBirth { dict["date_of_birth"] = dateOfBirth }
        if let sexAtBirth { dict["sex_at_birth"] = sexAtBirth }
        if consentAccepted == true {
            dict["consent"] = ["terms": true, "health_data": true]
        }
        if let conditions { dict["conditions"] = conditions }
        if let allergies { dict["allergies"] = allergies }
        if let takesMedicines { dict["takes_medicines"] = takesMedicines }
        if let medications { dict["medications"] = medications }
        if let pregnancyStatus { dict["pregnancy_status"] = pregnancyStatus }
        if let prostateUrinaryIssue { dict["prostate_urinary_issue"] = prostateUrinaryIssue }
        if let firstGoal { dict["first_goal"] = firstGoal }
        if let heightCm { dict["height_cm"] = heightCm }
        if let weightKg { dict["weight_kg"] = weightKg }
        return dict
    }
}

// MARK: - Trends Domain Models

public enum TrendDirection: String, Sendable {
    case rising
    case falling
    case stable

    public var systemImage: String {
        switch self {
        case .rising: "arrow.up.right"
        case .falling: "arrow.down.right"
        case .stable: "arrow.right"
        }
    }
}

public struct TrendInsight: Equatable, Sendable {
    public let marker: String?
    public let title: String
    public let body: String

    public init(marker: String?, title: String, body: String) {
        self.marker = marker
        self.title = title
        self.body = body
    }
}

public struct TrendPoint: Identifiable, Hashable, Sendable {
    public let id: String
    public let reportId: Int?
    public let date: Date
    public let dateLabel: String
    public let dateSource: String
    public let value: Double
    public let rawValue: String
    public let status: ValueStatus
    public let severity: String

    public init(
        id: String = UUID().uuidString,
        reportId: Int? = nil,
        date: Date,
        dateLabel: String,
        dateSource: String = "report",
        value: Double,
        rawValue: String,
        status: ValueStatus = .neutral,
        severity: String = "unknown"
    ) {
        self.id = id
        self.reportId = reportId
        self.date = date
        self.dateLabel = dateLabel
        self.dateSource = dateSource
        self.value = value
        self.rawValue = rawValue
        self.status = status
        self.severity = severity
    }
}

public struct TrendSeries: Hashable, Sendable {
    public let marker: String
    public let unit: String
    public let points: [TrendPoint]
    public let low: Double?
    public let high: Double?
    public let unitCorrected: Bool
    public let rangeLabel: String?
    public let alertTitle: String?
    public let alertBody: String?
    public let alertLevel: ValueStatus?
    public let reasoningFactors: [String]
    public let dataProvenance: DataProvenanceDTO?

    public init(
        marker: String,
        unit: String,
        points: [TrendPoint],
        low: Double? = nil,
        high: Double? = nil,
        unitCorrected: Bool = false,
        rangeLabel: String? = nil,
        alertTitle: String? = nil,
        alertBody: String? = nil,
        alertLevel: ValueStatus? = nil,
        reasoningFactors: [String] = [],
        dataProvenance: DataProvenanceDTO? = nil
    ) {
        self.marker = marker
        self.unit = unit
        self.points = points
        self.low = low
        self.high = high
        self.unitCorrected = unitCorrected
        self.rangeLabel = rangeLabel
        self.alertTitle = alertTitle
        self.alertBody = alertBody
        self.alertLevel = alertLevel
        self.reasoningFactors = reasoningFactors
        self.dataProvenance = dataProvenance
    }
}

public struct MarkerTrend: Identifiable, Hashable, Sendable {
    public var id: String { marker }
    public let marker: String
    public let unit: String
    public let focus: Bool
    public let direction: TrendDirection
    public let latestStatus: ValueStatus
    public let pointCount: Int
    public let series: TrendSeries

    public var latestValueLabel: String {
        guard let last = series.points.last else { return "—" }
        return unit.isEmpty ? last.rawValue : "\(last.rawValue) \(unit)"
    }

    public init(
        marker: String,
        unit: String,
        focus: Bool,
        direction: TrendDirection,
        latestStatus: ValueStatus,
        pointCount: Int,
        series: TrendSeries
    ) {
        self.marker = marker
        self.unit = unit
        self.focus = focus
        self.direction = direction
        self.latestStatus = latestStatus
        self.pointCount = pointCount
        self.series = series
    }
}

public struct TrendOverview: Equatable, Sendable {
    public let reportsCount: Int
    public let needsReports: Bool
    public let insight: TrendInsight?
    public let trends: [MarkerTrend]

    public var attentionTrends: [MarkerTrend] {
        trends.filter { $0.series.alertTitle != nil || $0.latestStatus == .warn || $0.latestStatus == .error }
    }

    public init(reportsCount: Int, needsReports: Bool, insight: TrendInsight?, trends: [MarkerTrend]) {
        self.reportsCount = reportsCount
        self.needsReports = needsReports
        self.insight = insight
        self.trends = trends
    }
}

// MARK: - Wellness Domain Models

public struct WellnessDay: Identifiable, Equatable, Codable, Sendable {
    public var id: String { date }
    public let date: String
    public let waterMl: Int
    public let waterGoalMl: Int?
    public let waterGoalNote: String
    public let steps: Int
    public let stepGoal: Int
    public let stepGoalNote: String
    public let exerciseLabel: String?
    public let exerciseMinutes: Int
    public let checkIn: WellnessCheckInDTO?
    public let sleepMinutes: Int?
    public let dailyTip: String
    public let pendingSyncCount: Int
    public let isOffline: Bool

    public var waterProgress: Double {
        guard let goal = waterGoalMl, goal > 0 else { return 0 }
        return min(1.0, Double(waterMl) / Double(goal))
    }

    public var stepProgress: Double {
        guard stepGoal > 0 else { return 0 }
        return min(1.0, Double(steps) / Double(stepGoal))
    }

    public var movementProgress: Double {
        min(1.0, Double(exerciseMinutes) / 20.0)
    }

    /// 0..100 habit score matching Flutter WellnessDay:
    /// Water 40%, Steps 40%, Movement 20%.
    /// If clinician fluid restriction hides water goal (`waterGoalMl == nil`), reweights Steps 67% / Movement 33%.
    public var habitScore: Int {
        if let goal = waterGoalMl, goal > 0 {
            let score = waterProgress * 40.0 + stepProgress * 40.0 + movementProgress * 20.0
            return Int(score.rounded())
        } else {
            let score = stepProgress * (200.0 / 3.0) + movementProgress * (100.0 / 3.0)
            return Int(score.rounded())
        }
    }

    public var nextStep: String {
        if let goal = waterGoalMl, goal > 0, waterMl < goal {
            let remaining = goal - waterMl
            return "Drink \(remaining) ml more water today."
        }
        if steps < stepGoal {
            let remaining = stepGoal - steps
            return "Add \(remaining.formatted()) more steps to hit your goal."
        }
        if exerciseMinutes < 20 {
            let remaining = 20 - exerciseMinutes
            return "Log \(remaining) min of movement to complete today."
        }
        return "All daily goals met — great consistency."
    }

    public init(
        date: String,
        waterMl: Int = 0,
        waterGoalMl: Int? = 2000,
        waterGoalNote: String = "A general starting estimate.",
        steps: Int = 0,
        stepGoal: Int = 6000,
        stepGoalNote: String = "A general starting goal.",
        exerciseLabel: String? = nil,
        exerciseMinutes: Int = 0,
        checkIn: WellnessCheckInDTO? = nil,
        sleepMinutes: Int? = nil,
        dailyTip: String = "Small, steady habits add up faster than perfection.",
        pendingSyncCount: Int = 0,
        isOffline: Bool = false
    ) {
        self.date = date
        self.waterMl = waterMl
        self.waterGoalMl = waterGoalMl
        self.waterGoalNote = waterGoalNote
        self.steps = steps
        self.stepGoal = stepGoal
        self.stepGoalNote = stepGoalNote
        self.exerciseLabel = exerciseLabel
        self.exerciseMinutes = exerciseMinutes
        self.checkIn = checkIn
        self.sleepMinutes = sleepMinutes
        self.dailyTip = dailyTip
        self.pendingSyncCount = pendingSyncCount
        self.isOffline = isOffline
    }

    public init(dto: WellnessDayDTO, pendingSyncCount: Int = 0, isOffline: Bool = false) {
        self.init(
            date: dto.date,
            waterMl: dto.waterMl,
            waterGoalMl: dto.waterGoalMl,
            waterGoalNote: dto.waterGoalNote ?? "A general starting estimate.",
            steps: dto.steps,
            stepGoal: dto.stepGoal,
            stepGoalNote: dto.stepGoalNote ?? "A general starting goal.",
            exerciseLabel: dto.exerciseLabel,
            exerciseMinutes: dto.exerciseMinutes,
            checkIn: dto.checkin,
            sleepMinutes: dto.sleepMinutes,
            dailyTip: dto.dailyTip ?? "Small, steady habits add up faster than perfection.",
            pendingSyncCount: pendingSyncCount,
            isOffline: isOffline
        )
    }
}

// MARK: - Date Parsing Helpers

public enum AppDateFormatting {
    private static let isoDayFormatter: DateFormatter = {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    private static let displayFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateStyle = .medium
        f.timeStyle = .none
        return f
    }()

    public static func isoDay(from date: Date = Date()) -> String {
        isoDayFormatter.string(from: date)
    }

    public static func parseISODay(_ raw: String?) -> Date? {
        guard let raw, !raw.isEmpty else { return nil }
        let prefix = String(raw.prefix(10))
        return isoDayFormatter.date(from: prefix)
    }

    public static func displayDate(from raw: String?) -> String {
        guard let date = parseISODay(raw) else { return raw ?? "Unknown date" }
        return displayFormatter.string(from: date)
    }

    public static func currentTimezoneOffsetMinutes() -> Int {
        TimeZone.current.secondsFromGMT() / 60
    }
}
