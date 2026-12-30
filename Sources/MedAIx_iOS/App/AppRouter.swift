import Foundation
import Observation
import SwiftUI

public enum AppRoute: Hashable, Sendable {
    case uploadReport
    case reportDetail(Int)
    case trendsOverview
    case trendDetail(String)
    case meds
    case scanLabel
    case gallery
    case doctorMatch
    case share
    case doctorPortal(String)
    case reminders
    case profile
    case terms
    case privacy
    case support
}

@MainActor
@Observable
public final class AppRouter {
    public var selectedTab: AppTab = .home
    public var homePath = NavigationPath()
    public var reportsPath = NavigationPath()
    public var wellnessPath = NavigationPath()
    public var settingsPath = NavigationPath()

    public init() {}

    public func popToRoot(_ tab: AppTab) {
        switch tab {
        case .home: homePath = NavigationPath()
        case .reports: reportsPath = NavigationPath()
        case .wellness: wellnessPath = NavigationPath()
        case .settings: settingsPath = NavigationPath()
        }
    }

    public func openUpload() {
        selectedTab = .reports
        reportsPath = NavigationPath()
        reportsPath.append(AppRoute.uploadReport)
    }

    public func openReport(id: Int) {
        selectedTab = .reports
        reportsPath = NavigationPath()
        reportsPath.append(AppRoute.reportDetail(id))
    }

    public func openTrends(marker: String? = nil) {
        selectedTab = .reports
        reportsPath = NavigationPath()
        if let marker {
            reportsPath.append(AppRoute.trendDetail(marker))
        } else {
            reportsPath.append(AppRoute.trendsOverview)
        }
    }

    public func push(_ route: AppRoute, in tab: AppTab? = nil) {
        let target = tab ?? selectedTab
        selectedTab = target
        switch target {
        case .home: homePath.append(route)
        case .reports: reportsPath.append(route)
        case .wellness: wellnessPath.append(route)
        case .settings: settingsPath.append(route)
        }
    }
}

@MainActor
@Observable
public final class ToastManager {
    public private(set) var current: ToastMessage?
    private var currentAction: (() -> Void)?
    private var dismissTask: Task<Void, Never>?

    public init() {}

    public func show(_ text: String, actionLabel: String? = nil, duration: Double = AppMotion.toast, action: (() -> Void)? = nil) {
        dismissTask?.cancel()
        current = ToastMessage(text: text, actionLabel: actionLabel)
        currentAction = action
        dismissTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(duration))
            guard !Task.isCancelled else { return }
            self?.current = nil
            self?.currentAction = nil
        }
    }

    public func triggerAction() {
        let action = currentAction
        dismissTask?.cancel()
        current = nil
        currentAction = nil
        action?()
    }
}
