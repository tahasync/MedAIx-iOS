import Foundation

public struct FeatureFlags: Sendable {
    public let sprint: Int
    public let healthKitEnabled: Bool

    public var trends: Bool { sprint >= 3 }
    public var wellness: Bool { sprint >= 4 }
    public var meds: Bool { sprint >= 9 }
    public var scan: Bool { sprint >= 10 }
    public var doctorMatch: Bool { sprint >= 11 }
    public var share: Bool { sprint >= 12 }
    public var reminders: Bool { sprint >= 13 }

    public static let sprint6 = FeatureFlags(sprint: 6, healthKitEnabled: false)
}

public enum AppConfig {
    public static let defaultAPIBaseURL = "https://medaix.onrender.com"
    public static let firebaseProjectID = "tahasyncmedaix"

    public static var bundledAPIBaseURL: String {
        let value = Bundle.main.object(forInfoDictionaryKey: "MedAIxAPIBaseURL") as? String
        let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return trimmed.isEmpty ? defaultAPIBaseURL : trimmed
    }

    public static var bundledFirebaseAPIKey: String {
        let value = Bundle.main.object(forInfoDictionaryKey: "MedAIxFirebaseAPIKey") as? String
        return value?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }

    public static var bundledGoogleIOSClientID: String {
        let value = Bundle.main.object(forInfoDictionaryKey: "GOOGLE_IOS_CLIENT_ID") as? String
        return value?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }

    public static var appVersion: String {
        let short = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0.0"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
        return "\(short) (\(build))"
    }
}
