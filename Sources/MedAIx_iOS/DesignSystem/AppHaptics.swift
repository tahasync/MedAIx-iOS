import Foundation
#if canImport(UIKit)
import UIKit
#endif

@MainActor
public final class AppHaptics {
    public static let shared = AppHaptics()

    public var isEnabled: Bool = true
    private var lastEventTime: Date = .distantPast
    private let throttleInterval: TimeInterval = 0.06

    private init() {}

    private func canFire() -> Bool {
        guard isEnabled else { return false }
        let now = Date()
        guard now.timeIntervalSince(lastEventTime) >= throttleInterval else { return false }
        lastEventTime = now
        return true
    }

    public func light() {
        guard canFire() else { return }
        #if canImport(UIKit)
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        #endif
    }

    public func medium() {
        guard canFire() else { return }
        #if canImport(UIKit)
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        #endif
    }

    public func selection() {
        guard canFire() else { return }
        #if canImport(UIKit)
        UISelectionFeedbackGenerator().selectionChanged()
        #endif
    }

    public func success() {
        guard canFire() else { return }
        #if canImport(UIKit)
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        #endif
    }

    public func warning() {
        guard canFire() else { return }
        #if canImport(UIKit)
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
        #endif
    }

    public func error() {
        guard canFire() else { return }
        #if canImport(UIKit)
        UINotificationFeedbackGenerator().notificationOccurred(.error)
        #endif
    }
}
