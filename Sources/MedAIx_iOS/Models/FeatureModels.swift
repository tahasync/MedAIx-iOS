import Foundation

// MARK: - Severity Mapping (mirrors `features/reports/data/severity.dart`)

public enum LabSeverity {
    public static func key(_ raw: String) -> String {
        let normalized = raw
            .lowercased()
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: #"\s+"#, with: "_", options: .regularExpression)
        switch normalized {
        case "normal", "in_range": return "normal"
        case "slightly_low": return "slightly_low"
        case "slightly_high": return "slightly_high"
        case "low", "very_low": return "low"
        case "high", "very_high", "out_of_range": return "high"
        case "critical": return "critical"
        default: return "unknown"
        }
    }

    public static func status(_ raw: String) -> ValueStatus {
        switch key(raw) {
        case "normal": .ok
        case "slightly_low", "slightly_high": .warn
        case "low", "high", "critical": .error
        default: .neutral
        }
    }

    public static func label(_ raw: String) -> String {
        switch key(raw) {
        case "normal": "Normal"
        case "slightly_low": "Slightly low"
        case "slightly_high": "Slightly high"
        case "low": "Low"
        case "high": "High"
        case "critical": "Critical"
        default: "Unrated"
        }
    }
}

// MARK: - Medications & Label Scan Models

public struct Medicine: Identifiable, Codable, Hashable, Sendable {
    public let id: Int
    public var name: String
    public var dosage: String
    public var frequency: String
    public var scheduleTimes: [String]
    public var isArchived: Bool
    public var notes: String

    public init(
        id: Int,
        name: String,
        dosage: String = "",
        frequency: String = "Once daily",
        scheduleTimes: [String] = ["08:00"],
        isArchived: Bool = false,
        notes: String = ""
    ) {
        self.id = id
        self.name = name
        self.dosage = dosage
        self.frequency = frequency
        self.scheduleTimes = scheduleTimes
        self.isArchived = isArchived
        self.notes = notes
    }

    public var displayTitle: String {
        dosage.isEmpty ? name : "\(name) \(dosage)"
    }
}

public struct InteractionWarning: Identifiable, Equatable, Sendable {
    public var id: String { title }
    public let title: String
    public let body: String

    public init(title: String, body: String) {
        self.title = title
        self.body = body
    }
}

public struct ScanResult: Equatable, Sendable {
    public let readName: String
    public let genericName: String
    public let dosage: String
    public let safeWithCurrent: Bool
    public let note: String

    public init(readName: String, genericName: String, dosage: String = "", safeWithCurrent: Bool, note: String) {
        self.readName = readName
        self.genericName = genericName
        self.dosage = dosage
        self.safeWithCurrent = safeWithCurrent
        self.note = note
    }
}

// MARK: - Share & Doctor Portal Models

public struct ShareSession: Identifiable, Equatable, Codable, Sendable {
    public var id: String { code }
    public let code: String
    public let minutes: Int
    public let createdAt: Date
    public let expiresAt: Date

    public init(code: String, minutes: Int, createdAt: Date, expiresAt: Date) {
        self.code = code
        self.minutes = minutes
        self.createdAt = createdAt
        self.expiresAt = expiresAt
    }

    public func remaining(from now: Date = Date()) -> TimeInterval {
        max(0, expiresAt.timeIntervalSince(now))
    }

    public func isExpired(at now: Date = Date()) -> Bool {
        now >= expiresAt
    }

    public static func formatCountdown(_ seconds: TimeInterval) -> String {
        let clamped = max(0, min(359_999, Int(seconds.rounded(.down))))
        let m = clamped / 60
        let s = clamped % 60
        return String(format: "%02d:%02d", m, s)
    }
}

public enum SharedRecordKind: String, Codable, Sendable {
    case report
    case medicines
}

public struct SharedRecord: Identifiable, Equatable, Sendable {
    public var id: String { "\(kind.rawValue)-\(title)" }
    public let kind: SharedRecordKind
    public let title: String
    public let subtitle: String?

    public init(kind: SharedRecordKind, title: String, subtitle: String? = nil) {
        self.kind = kind
        self.title = title
        self.subtitle = subtitle
    }
}

public struct DoctorPortalViewData: Equatable, Sendable {
    public let patientName: String
    public let summary: String
    public let records: [SharedRecord]
    public let expiresAt: Date

    public init(patientName: String, summary: String, records: [SharedRecord], expiresAt: Date) {
        self.patientName = patientName
        self.summary = summary
        self.records = records
        self.expiresAt = expiresAt
    }
}

// MARK: - Doctor Match Models

public struct SpecialistMatch: Equatable, Sendable {
    public let specialist: String
    public let why: String

    public init(specialist: String, why: String) {
        self.specialist = specialist
        self.why = why
    }
}

// MARK: - Gallery Models

public enum GalleryItemKind: String, CaseIterable, Sendable {
    case all = "All"
    case report = "Reports"
    case label = "Labels"
}

public struct GalleryItem: Identifiable, Hashable, Sendable {
    public let id: String
    public let kind: GalleryItemKind
    public let title: String
    public let dateLabel: String
    public let subtitle: String
    public let status: ValueStatus
    public let reportId: Int?
    public let medicineId: Int?
    public let localImagePath: String?

    public init(
        id: String,
        kind: GalleryItemKind,
        title: String,
        dateLabel: String,
        subtitle: String,
        status: ValueStatus = .neutral,
        reportId: Int? = nil,
        medicineId: Int? = nil,
        localImagePath: String? = nil
    ) {
        self.id = id
        self.kind = kind
        self.title = title
        self.dateLabel = dateLabel
        self.subtitle = subtitle
        self.status = status
        self.reportId = reportId
        self.medicineId = medicineId
        self.localImagePath = localImagePath
    }
}

// MARK: - Reminders Model (mirrors `features/settings/data/settings_repository.dart`)

public struct ReminderSettings: Codable, Equatable, Sendable {
    public var medicines: Bool
    public var water: Bool
    public var followUp: Bool
    public var movement: Bool
    public var sleep: Bool
    public var waterIntervalHours: Int
    public var movementHour: Int
    public var sleepHour: Int

    public init(
        medicines: Bool = true,
        water: Bool = true,
        followUp: Bool = false,
        movement: Bool = false,
        sleep: Bool = false,
        waterIntervalHours: Int = 2,
        movementHour: Int = 16,
        sleepHour: Int = 21
    ) {
        self.medicines = medicines
        self.water = water
        self.followUp = followUp
        self.movement = movement
        self.sleep = sleep
        self.waterIntervalHours = waterIntervalHours
        self.movementHour = movementHour
        self.sleepHour = sleepHour
    }
}
