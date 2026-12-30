import Foundation

public let kBuildSprint = 7
public let kAllSprints = 99

/// Controls which roadmap epics are visible in this build.
/// Mirrors `MedAIx/app/lib/core/features.dart`, with optional toggles for
/// previewing Sprint 9–13 modules (Meds, Scan, Doctor, Share, Reminders) and
/// Apple HealthKit import on device.
public struct FeatureFlags: Sendable, Equatable {
    public let sprint: Int
    public let healthKitEnabled: Bool
    public let enablePreviewModules: Bool

    public init(
        sprint: Int = kBuildSprint,
        healthKitEnabled: Bool = true,
        enablePreviewModules: Bool = true
    ) {
        self.sprint = sprint
        self.healthKitEnabled = healthKitEnabled
        self.enablePreviewModules = enablePreviewModules
    }

    public var trends: Bool { sprint >= 3 }
    public var wellness: Bool { sprint >= 4 }
    public var meds: Bool { enablePreviewModules || sprint >= 9 }
    public var scan: Bool { enablePreviewModules || sprint >= 10 }
    public var doctorMatch: Bool { enablePreviewModules || sprint >= 11 }
    public var share: Bool { enablePreviewModules || sprint >= 12 }
    public var doctorPortal: Bool { enablePreviewModules || sprint >= 13 }
    public var reminders: Bool { enablePreviewModules || sprint >= 13 }
    public var dataExport: Bool { enablePreviewModules || sprint >= 13 }

    public static let sprint6 = FeatureFlags(sprint: 6, healthKitEnabled: false, enablePreviewModules: false)
    public static let sprint7 = FeatureFlags(sprint: 7, healthKitEnabled: true, enablePreviewModules: true)
    public static let all = FeatureFlags(sprint: kAllSprints, healthKitEnabled: true, enablePreviewModules: true)
}
