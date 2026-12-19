import Foundation
import Observation
import SwiftUI

public enum AppThemePreference: String, CaseIterable, Sendable {
    case system
    case light
    case dark

    public var colorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }
}

@MainActor
@Observable
public final class SettingsStore {
    private let defaults = UserDefaults.standard

    public var themePreference: AppThemePreference {
        didSet { defaults.set(themePreference.rawValue, forKey: Keys.themeMode) }
    }

    public var hapticsEnabled: Bool {
        didSet {
            defaults.set(hapticsEnabled, forKey: Keys.hapticsEnabled)
            AppHaptics.shared.isEnabled = hapticsEnabled
        }
    }

    public var onboardingSeen: Bool {
        didSet { defaults.set(onboardingSeen, forKey: Keys.onboardingSeen) }
    }

    public var demoModeEnabled: Bool {
        didSet { defaults.set(demoModeEnabled, forKey: Keys.demoMode) }
    }

    public var apiBaseURLOverride: String {
        didSet { defaults.set(apiBaseURLOverride, forKey: Keys.apiBaseURL) }
    }

    public var firebaseAPIKeyOverride: String {
        didSet { defaults.set(firebaseAPIKeyOverride, forKey: Keys.firebaseAPIKey) }
    }

    public var googleIOSClientIDOverride: String {
        didSet { defaults.set(googleIOSClientIDOverride, forKey: Keys.googleIOSClientID) }
    }

    public var effectiveAPIBaseURL: String {
        let trimmed = apiBaseURLOverride.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? AppConfig.bundledAPIBaseURL : trimmed
    }

    public var effectiveFirebaseAPIKey: String {
        let trimmed = firebaseAPIKeyOverride.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? AppConfig.bundledFirebaseAPIKey : trimmed
    }

    public var effectiveGoogleIOSClientID: String {
        let trimmed = googleIOSClientIDOverride.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? AppConfig.bundledGoogleIOSClientID : trimmed
    }

    public init() {
        let savedTheme = defaults.string(forKey: Keys.themeMode).flatMap(AppThemePreference.init(rawValue:))
        self.themePreference = savedTheme ?? .system

        if defaults.object(forKey: Keys.hapticsEnabled) == nil {
            self.hapticsEnabled = true
        } else {
            self.hapticsEnabled = defaults.bool(forKey: Keys.hapticsEnabled)
        }

        self.onboardingSeen = defaults.bool(forKey: Keys.onboardingSeen)
        self.demoModeEnabled = defaults.bool(forKey: Keys.demoMode)
        self.apiBaseURLOverride = defaults.string(forKey: Keys.apiBaseURL) ?? ""
        self.firebaseAPIKeyOverride = defaults.string(forKey: Keys.firebaseAPIKey) ?? ""
        self.googleIOSClientIDOverride = defaults.string(forKey: Keys.googleIOSClientID) ?? ""
        AppHaptics.shared.isEnabled = self.hapticsEnabled
    }

    private enum Keys {
        static let themeMode = "medaix.theme_mode"
        static let hapticsEnabled = "medaix.haptics_enabled"
        static let onboardingSeen = "medaix.onboarding_seen"
        static let demoMode = "medaix.demo_mode"
        static let apiBaseURL = "medaix.api_base_url"
        static let firebaseAPIKey = "medaix.firebase_api_key"
        static let googleIOSClientID = "medaix.google_ios_client_id"
    }
}
