import Foundation
import Observation

public enum AppUpdateConfig {
    public static let repoOwner = "tahasync"
    public static let repoName = "MedAIx-iOS"
    public static let apiURL = "https://api.github.com/repos/\(repoOwner)/\(repoName)/releases/latest"
    public static let latestReleaseURL = "https://github.com/\(repoOwner)/\(repoName)/releases/latest"
    public static let timeout: TimeInterval = 10
}

public struct ReleaseVersion: Comparable, Equatable, Hashable, Sendable {
    public let major: Int
    public let minor: Int
    public let patch: Int
    public let build: Int

    public init(_ major: Int, _ minor: Int, _ patch: Int, build: Int = 0) {
        self.major = major
        self.minor = minor
        self.patch = patch
        self.build = build
    }

    public var label: String {
        "v\(major).\(minor).\(patch)\(build > 0 ? "+\(build)" : "")"
    }

    public func withBuild(_ build: Int) -> ReleaseVersion {
        ReleaseVersion(major, minor, patch, build: build)
    }

    public static func < (lhs: ReleaseVersion, rhs: ReleaseVersion) -> Bool {
        if lhs.major != rhs.major { return lhs.major < rhs.major }
        if lhs.minor != rhs.minor { return lhs.minor < rhs.minor }
        if lhs.patch != rhs.patch { return lhs.patch < rhs.patch }
        return lhs.build < rhs.build
    }

    public static func parse(_ source: String) -> ReleaseVersion? {
        let text = source.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }

        // Matches MedAIx-<ref>-v1.0.1-2-unsigned.ipa
        if let assetMatch = text.range(
            of: #"-v(\d+)\.(\d+)\.(\d+)-(\d+)-(?:unsigned|release)\.ipa$"#,
            options: [.regularExpression, .caseInsensitive]
        ) {
            let sub = String(text[assetMatch])
            let nums = sub.components(separatedBy: CharacterSet.decimalDigits.inverted).compactMap(Int.init)
            if nums.count >= 4 {
                return ReleaseVersion(nums[0], nums[1], nums[2], build: nums[3])
            }
        }

        // Matches v1.0.1, 1.0.1, v1.0.1+2, v1.0.1-2
        if text.range(
            of: #"^v?\d+\.\d+\.\d+(?:[+-]\d+)?$"#,
            options: [.regularExpression, .caseInsensitive]
        ) != nil {
            let nums = text.components(separatedBy: CharacterSet.decimalDigits.inverted).compactMap(Int.init)
            if nums.count >= 3 {
                return ReleaseVersion(nums[0], nums[1], nums[2], build: nums.count >= 4 ? nums[3] : 0)
            }
        }
        return nil
    }
}

public struct UpdateInfo: Identifiable, Equatable, Sendable {
    public var id: String { tagName }
    public let tagName: String
    public let htmlURL: String
    public let body: String
    public let publishedAt: Date
    public let version: ReleaseVersion?
    public let ipaURL: String?

    public var downloadURL: URL? {
        if let ipaURL, !ipaURL.isEmpty, let url = URL(string: ipaURL) { return url }
        if !htmlURL.isEmpty, let url = URL(string: htmlURL) { return url }
        return URL(string: AppUpdateConfig.latestReleaseURL)
    }

    public var versionLabel: String {
        version?.label ?? tagName
    }
}

@MainActor
@Observable
public final class UpdateCheckerService {
    public private(set) var availableUpdate: UpdateInfo?
    public private(set) var isChecking = false
    public var hasPromptedThisSession = false

    public init() {}

    public var installedVersion: ReleaseVersion {
        let short = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0.1"
        let buildStr = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
        let base = ReleaseVersion.parse(short) ?? ReleaseVersion(1, 0, 1)
        return base.withBuild(Int(buildStr) ?? 0)
    }

    public func checkForUpdate(force: Bool = false) async -> UpdateInfo? {
        guard !isChecking else { return availableUpdate }
        guard let url = URL(string: AppUpdateConfig.apiURL) else { return nil }

        isChecking = true
        defer { isChecking = false }

        var request = URLRequest(url: url)
        request.timeoutInterval = AppUpdateConfig.timeout
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, http.statusCode == 200 else { return nil }
            let release = try JSONDecoder().decode(GitHubReleaseDTO.self, from: data)
            let tag = release.tagName.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !tag.isEmpty else { return nil }

            var ipaName: String?
            var ipaURL: String?
            for asset in release.assets ?? [] {
                if asset.name.lowercased().hasSuffix(".ipa") {
                    ipaName = asset.name
                    ipaURL = asset.browserDownloadURL
                    if ReleaseVersion.parse(asset.name) != nil { break }
                }
            }

            let parsedVersion = ipaName.flatMap(ReleaseVersion.parse) ?? ReleaseVersion.parse(tag)
            let info = UpdateInfo(
                tagName: tag,
                htmlURL: release.htmlURL ?? AppUpdateConfig.latestReleaseURL,
                body: release.body ?? "",
                publishedAt: release.publishedAt.flatMap { ISO8601DateFormatter().date(from: $0) } ?? Date(),
                version: parsedVersion,
                ipaURL: ipaURL
            )

            if force || (parsedVersion.map { $0 > installedVersion } ?? false) {
                availableUpdate = info
                return info
            }
            availableUpdate = nil
            return nil
        } catch {
            // Update checks are a courtesy and must never surface blocking errors.
            return nil
        }
    }

    public func dismissPrompt() {
        hasPromptedThisSession = true
    }
}

private struct GitHubReleaseDTO: Decodable {
    struct Asset: Decodable {
        let name: String
        let browserDownloadURL: String?

        enum CodingKeys: String, CodingKey {
            case name
            case browserDownloadURL = "browser_download_url"
        }
    }

    let tagName: String
    let htmlURL: String?
    let body: String?
    let publishedAt: String?
    let assets: [Asset]?

    enum CodingKeys: String, CodingKey {
        case body, assets
        case tagName = "tag_name"
        case htmlURL = "html_url"
        case publishedAt = "published_at"
    }
}
