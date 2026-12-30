import Foundation

// MARK: - Error Detail & Health

public struct APIDetailDTO: Decodable, Sendable {
    public let detail: String?
}

public struct HealthResponseDTO: Decodable, Sendable {
    public let status: String
    public let database: String?
}

public struct ReportTitleUpdateDTO: Encodable, Sendable {
    public let title: String
}

public struct ReportTitleResponseDTO: Decodable, Sendable {
    public let id: Int
    public let title: String
    public let derivedTitle: String?

    enum CodingKeys: String, CodingKey {
        case id, title
        case derivedTitle = "derived_title"
    }
}

// MARK: - Explainability Wire Models (v0.2.6)

public struct MatchedTermDTO: Codable, Hashable, Sendable {
    public let originalTerm: String
    public let plainLanguage: String
    public let category: String?

    enum CodingKeys: String, CodingKey {
        case category
        case originalTerm = "original_term"
        case plainLanguage = "plain_language"
    }
}

public struct DataProvenanceDTO: Codable, Hashable, Sendable {
    public let source: String?
    public let reportTitle: String?
    public let reportDate: String?
    public let dateSource: String?
    public let ocrConfidence: Double?
    public let reportIds: [Int]?
    public let clinicalBoundary: String?

    enum CodingKeys: String, CodingKey {
        case source
        case reportTitle = "report_title"
        case reportDate = "report_date"
        case dateSource = "date_source"
        case ocrConfidence = "ocr_confidence"
        case reportIds = "report_ids"
        case clinicalBoundary = "clinical_boundary"
    }
}

// MARK: - Reports Wire Models

public struct OcrUploadResultDTO: Decodable, Sendable {
    public let id: Int
    public let text: String
    public let language: String
    public let confidence: Double
    public let width: Int?
    public let height: Int?
    public let skewCorrectedDegrees: Double?
    public let title: String?
    public let attentionCount: Int?
    public let valuesRead: Int?
    public let valuesExpected: Int?
    public let parseNote: String?
    public let statusCode: String?
    public let statusText: String?
    public let duplicate: Bool?

    enum CodingKeys: String, CodingKey {
        case id, text, language, confidence, width, height, title, duplicate
        case skewCorrectedDegrees = "skew_corrected_degrees"
        case attentionCount = "attention_count"
        case valuesRead = "values_read"
        case valuesExpected = "values_expected"
        case parseNote = "parse_note"
        case statusCode = "status_code"
        case statusText = "status_text"
    }
}

public struct SimplifyRequestDTO: Encodable, Sendable {
    public let reportId: Int

    enum CodingKeys: String, CodingKey {
        case reportId = "report_id"
    }
}

public struct SimplifyResultDTO: Decodable, Sendable {
    public let id: Int
    public let originalText: String
    public let simplifiedText: String
    public let termsSimplified: Int?
    public let sentenceCount: Int?
    public let matchedTerms: [MatchedTermDTO]?
    public let reasoningFactors: [String]?
    public let dataProvenance: DataProvenanceDTO?
    public let note: String?
    public let statusCode: String?
    public let statusText: String?

    enum CodingKeys: String, CodingKey {
        case id, note
        case originalText = "original_text"
        case simplifiedText = "simplified_text"
        case termsSimplified = "terms_simplified"
        case sentenceCount = "sentence_count"
        case matchedTerms = "matched_terms"
        case reasoningFactors = "reasoning_factors"
        case dataProvenance = "data_provenance"
        case statusCode = "status_code"
        case statusText = "status_text"
    }
}

public struct ReportSummaryDTO: Decodable, Sendable {
    public let id: Int
    public let title: String?
    public let derivedTitle: String?
    public let reportDate: String?
    public let reportDateSource: String?
    public let uploadedAt: String
    public let confidence: Double?
    public let hasSimplified: Bool?
    public let imagePath: String?
    public let attentionCount: Int?
    public let valuesRead: Int?
    public let valuesExpected: Int?
    public let parseNote: String?
    public let statusCode: String?
    public let statusText: String?

    enum CodingKeys: String, CodingKey {
        case id, title, confidence
        case derivedTitle = "derived_title"
        case reportDate = "report_date"
        case reportDateSource = "report_date_source"
        case uploadedAt = "uploaded_at"
        case hasSimplified = "has_simplified"
        case imagePath = "image_path"
        case attentionCount = "attention_count"
        case valuesRead = "values_read"
        case valuesExpected = "values_expected"
        case parseNote = "parse_note"
        case statusCode = "status_code"
        case statusText = "status_text"
    }
}

// MARK: - Profile Wire Models

public struct ProfileConsentDTO: Codable, Sendable, Equatable {
    public let terms: Bool
    public let healthData: Bool
    public let version: String?
    public let acceptedAt: String?

    enum CodingKeys: String, CodingKey {
        case terms, version
        case healthData = "health_data"
        case acceptedAt = "accepted_at"
    }
}

public struct ProfileDTO: Decodable, Sendable {
    public let id: Int?
    public let name: String?
    public let email: String?
    public let dateOfBirth: String?
    public let age: Int?
    public let sexAtBirth: String?
    public let consent: ProfileConsentDTO?
    public let conditions: String?
    public let allergies: String?
    public let takesMedicines: Bool?
    public let medications: String?
    public let pregnancyStatus: String?
    public let prostateUrinaryIssue: String?
    public let firstGoal: String?
    public let heightCm: Double?
    public let weightKg: Double?
    public let onboardingComplete: Bool?

    enum CodingKeys: String, CodingKey {
        case id, name, email, age, consent, conditions, allergies, medications
        case dateOfBirth = "date_of_birth"
        case sexAtBirth = "sex_at_birth"
        case takesMedicines = "takes_medicines"
        case pregnancyStatus = "pregnancy_status"
        case prostateUrinaryIssue = "prostate_urinary_issue"
        case firstGoal = "first_goal"
        case heightCm = "height_cm"
        case weightKg = "weight_kg"
        case onboardingComplete = "onboarding_complete"
    }
}

public struct DeletedResponseDTO: Decodable, Sendable {
    public let deleted: Bool
    public let count: Int?
}

// MARK: - Trends Wire Models

public struct RiskTrendsResponseDTO: Decodable, Sendable {
    public let reportsCount: Int
    public let needsReports: Bool
    public let generatedAt: String?
    public let focusMarkers: [String]?
    public let insight: TrendInsightDTO?
    public let trends: [MarkerTrendDTO]

    enum CodingKeys: String, CodingKey {
        case insight, trends
        case reportsCount = "reports_count"
        case needsReports = "needs_reports"
        case generatedAt = "generated_at"
        case focusMarkers = "focus_markers"
    }
}

public struct TrendInsightDTO: Decodable, Sendable {
    public let marker: String?
    public let title: String
    public let body: String
}

public struct MarkerTrendDTO: Decodable, Sendable {
    public let marker: String
    public let unit: String?
    public let unitCorrected: Bool?
    public let focus: Bool?
    public let range: TrendRangeDTO?
    public let direction: String?
    public let points: [TrendPointDTO]
    public let alert: TrendAlertDTO?
    public let reasoningFactors: [String]?
    public let dataProvenance: DataProvenanceDTO?

    enum CodingKeys: String, CodingKey {
        case marker, unit, focus, range, direction, points, alert
        case unitCorrected = "unit_corrected"
        case reasoningFactors = "reasoning_factors"
        case dataProvenance = "data_provenance"
    }
}

public struct TrendRangeDTO: Decodable, Sendable {
    public let low: Double?
    public let high: Double?
    public let rawLow: String?
    public let rawHigh: String?
    public let label: String?
    public let source: String?

    enum CodingKeys: String, CodingKey {
        case low, high, label, source
        case rawLow = "raw_low"
        case rawHigh = "raw_high"
    }
}

public struct TrendPointDTO: Decodable, Sendable {
    public let reportId: Int?
    public let date: String
    public let dateSource: String?
    public let label: String?
    public let value: Double
    public let rawValue: String?
    public let status: String?
    public let severity: String?

    enum CodingKeys: String, CodingKey {
        case date, label, value, status, severity
        case reportId = "report_id"
        case dateSource = "date_source"
        case rawValue = "raw_value"
    }
}

public struct TrendAlertDTO: Decodable, Sendable {
    public let level: String?
    public let code: String?
    public let title: String
    public let body: String
}

// MARK: - Wellness Wire Models

public struct WellnessCheckInDTO: Codable, Sendable, Equatable {
    public let score: Int
    public let note: String?
}

public struct WellnessDayDTO: Codable, Sendable, Equatable {
    public let date: String
    public let waterMl: Int
    public let waterGoalMl: Int?
    public let waterGoalNote: String?
    public let steps: Int
    public let stepGoal: Int
    public let stepGoalNote: String?
    public let exerciseLabel: String?
    public let exerciseMinutes: Int
    public let checkin: WellnessCheckInDTO?
    public let sleepMinutes: Int?
    public let dailyTip: String?

    enum CodingKeys: String, CodingKey {
        case date, steps, checkin
        case waterMl = "water_ml"
        case waterGoalMl = "water_goal_ml"
        case waterGoalNote = "water_goal_note"
        case stepGoal = "step_goal"
        case stepGoalNote = "step_goal_note"
        case exerciseLabel = "exercise_label"
        case exerciseMinutes = "exercise_minutes"
        case sleepMinutes = "sleep_minutes"
        case dailyTip = "daily_tip"
    }
}

public struct WellnessWeekDTO: Decodable, Sendable {
    public let days: [WellnessDayDTO]
}

public struct WellnessLogRequestDTO: Codable, Sendable, Equatable {
    public let clientId: String
    public let type: String
    public let value: Int
    public let label: String?
    public let note: String?
    public let occurredAt: String
    public let timezoneOffsetMinutes: Int

    enum CodingKeys: String, CodingKey {
        case type, value, label, note
        case clientId = "client_id"
        case occurredAt = "occurred_at"
        case timezoneOffsetMinutes = "timezone_offset_minutes"
    }
}

public struct ImportedStepsRequestDTO: Encodable, Sendable {
    public let steps: Int
    public let timezoneOffsetMinutes: Int

    enum CodingKeys: String, CodingKey {
        case steps
        case timezoneOffsetMinutes = "timezone_offset_minutes"
    }
}

public struct ImportedSleepRequestDTO: Encodable, Sendable {
    public let minutes: Int
    public let source: String?
    public let timezoneOffsetMinutes: Int

    enum CodingKeys: String, CodingKey {
        case minutes, source
        case timezoneOffsetMinutes = "timezone_offset_minutes"
    }
}

// MARK: - Experimental Screening Wire Models (v0.2.6)

public struct DengueScreeningRequestDTO: Encodable, Sendable {
    public let age: Double
    public let gender: String
    public let hemoglobinGDl: Double?
    public let wbcCount: Double?
    public let plateletCount: Double?
    public let plateletDistributionWidth: Double?

    enum CodingKeys: String, CodingKey {
        case age, gender
        case hemoglobinGDl = "hemoglobin_g_dl"
        case wbcCount = "wbc_count"
        case plateletCount = "platelet_count"
        case plateletDistributionWidth = "platelet_distribution_width"
    }
}

public struct AnemiaScreeningRequestDTO: Encodable, Sendable {
    public let hemoglobin: Double
    public let mch: Double
    public let mchc: Double
    public let mcv: Double
}

public struct ExperimentalScreeningResponseDTO: Decodable, Equatable, Sendable {
    public let status: String
    public let modelVersion: String
    public let positiveLabelScore: Double
    public let outsideTrainingRange: [String]
    public let notice: String

    enum CodingKeys: String, CodingKey {
        case status, notice
        case modelVersion = "model_version"
        case positiveLabelScore = "positive_label_score"
        case outsideTrainingRange = "outside_training_range"
    }
}
