import AppKit
import Foundation

struct AppRelease: Identifiable, Equatable, Sendable {
    struct SemanticVersion: Comparable, Equatable, Sendable, CustomStringConvertible {
        let major: Int
        let minor: Int
        let patch: Int
        let prereleaseTag: String?
        let prereleaseNumber: Int?
        let raw: String

        init(_ string: String) {
            let trimmed = string.trimmingCharacters(in: .whitespacesAndNewlines)
            let stripped = trimmed.hasPrefix("v") || trimmed.hasPrefix("V") ? String(trimmed.dropFirst()) : trimmed
            self.raw = stripped

            let match = stripped.firstMatch(of: /^(\d+)(?:\.(\d+))?(?:\.(\d+))?(?:-([A-Za-z0-9]+)(?:\.(\d+))?)?/)
            self.major = match.flatMap { Int($0.1) } ?? 0
            self.minor = match.flatMap { $0.2.flatMap { Int($0) } } ?? 0
            self.patch = match.flatMap { $0.3.flatMap { Int($0) } } ?? 0
            self.prereleaseTag = match.flatMap { $0.4.map { String($0) } }
            self.prereleaseNumber = match.flatMap { $0.5.flatMap { Int($0) } }
        }

        var description: String {
            self.raw
        }

        static func < (lhs: SemanticVersion, rhs: SemanticVersion) -> Bool {
            if lhs.major != rhs.major { return lhs.major < rhs.major }
            if lhs.minor != rhs.minor { return lhs.minor < rhs.minor }
            if lhs.patch != rhs.patch { return lhs.patch < rhs.patch }

            switch (lhs.prereleaseTag, rhs.prereleaseTag) {
            case (nil, nil):
                return false
            case (.some, nil):
                return true
            case (nil, .some):
                return false
            case let (lTag?, rTag?):
                if lTag.caseInsensitiveCompare(rTag) != .orderedSame {
                    return lTag.localizedCaseInsensitiveCompare(rTag) == .orderedAscending
                }
                return (lhs.prereleaseNumber ?? 0) < (rhs.prereleaseNumber ?? 0)
            }
        }
    }

    let tagName: String
    let title: String
    let changelog: String
    let publishedAt: Date?
    let htmlURL: URL?
    let dmgURL: URL?
    let dmgFileName: String?
    let dmgSize: Int64?

    var id: String { self.tagName }
    var version: SemanticVersion { SemanticVersion(self.tagName) }
}

@MainActor
@Observable
final class UpdaterService {
    static let repoOwner = "openthot"
    static let repoName = "kaset-pro"
    static let releasesAPIURL = URL(string: "https://api.github.com/repos/\(repoOwner)/\(repoName)/releases?per_page=15")!
    static let releasesPageURL = URL(string: "https://github.com/\(repoOwner)/\(repoName)/releases")!

    private enum DefaultsKey {
        static let automaticChecks = "updater.automaticChecksEnabled"
        static let lastCheckDate = "updater.lastUpdateCheckDate"
        static let skippedVersion = "updater.skippedVersion"
    }

    private let defaults: UserDefaults
    private let session: URLSession
    private var automaticCheckTask: Task<Void, Never>?

    var automaticChecksEnabled: Bool {
        didSet {
            self.defaults.set(self.automaticChecksEnabled, forKey: DefaultsKey.automaticChecks)
            if self.automaticChecksEnabled {
                self.startAutomaticChecks()
            } else {
                self.automaticCheckTask?.cancel()
                self.automaticCheckTask = nil
            }
        }
    }

    private(set) var lastUpdateCheckDate: Date? {
        didSet {
            self.defaults.set(self.lastUpdateCheckDate, forKey: DefaultsKey.lastCheckDate)
        }
    }

    private(set) var isCheckingForUpdates = false
    private(set) var isInstallingUpdate = false
    private(set) var installProgress: Double?
    private(set) var installStatusMessage: String?
    private(set) var availableUpdate: AppRelease?
    private(set) var releases: [AppRelease] = []
    private(set) var lastError: String?
    var isPresentingUpdateSheet = false

    var canCheckForUpdates: Bool {
        !self.isCheckingForUpdates && !self.isInstallingUpdate
    }

    var currentVersion: AppRelease.SemanticVersion {
        let short = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0-pro.1"
        return AppRelease.SemanticVersion(short)
    }

    var skippedVersion: String? {
        get { self.defaults.string(forKey: DefaultsKey.skippedVersion) }
        set { self.defaults.set(newValue, forKey: DefaultsKey.skippedVersion) }
    }

    init(defaults: UserDefaults = .standard, session: URLSession = .shared) {
        self.defaults = defaults
        self.session = session
        if defaults.object(forKey: DefaultsKey.automaticChecks) == nil {
            self.automaticChecksEnabled = true
        } else {
            self.automaticChecksEnabled = defaults.bool(forKey: DefaultsKey.automaticChecks)
        }
        self.lastUpdateCheckDate = defaults.object(forKey: DefaultsKey.lastCheckDate) as? Date
    }

    func startAutomaticChecks() {
        guard self.automaticChecksEnabled, self.automaticCheckTask == nil else { return }
        self.automaticCheckTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { return }
                let intervalSinceLast = self.lastUpdateCheckDate.map { Date.now.timeIntervalSince($0) } ?? .infinity
                if intervalSinceLast >= 3600 {
                    await self.checkForUpdates(interactive: false)
                }
                try? await Task.sleep(for: .seconds(86400))
            }
        }
    }

    func checkForUpdates() {
        Task {
            await self.checkForUpdates(interactive: true)
        }
    }

    func showChangelogs() {
        self.isPresentingUpdateSheet = true
        if self.releases.isEmpty && !self.isCheckingForUpdates {
            self.checkForUpdates()
        }
    }

    func skipAvailableUpdate() {
        if let tag = self.availableUpdate?.tagName {
            self.skippedVersion = tag
        }
        self.isPresentingUpdateSheet = false
    }

    @discardableResult
    func checkForUpdates(interactive: Bool) async -> Bool {
        guard !self.isCheckingForUpdates else { return false }
        self.isCheckingForUpdates = true
        self.lastError = nil
        defer { self.isCheckingForUpdates = false }

        do {
            let fetched = try await Self.fetchReleases(from: Self.releasesAPIURL, session: self.session)
            self.releases = fetched
            self.lastUpdateCheckDate = .now

            let current = self.currentVersion
            if let latest = fetched.first, latest.version > current {
                self.availableUpdate = latest
                if interactive || self.skippedVersion != latest.tagName {
                    self.isPresentingUpdateSheet = true
                }
                return true
            } else {
                self.availableUpdate = nil
                if interactive {
                    self.isPresentingUpdateSheet = true
                }
                return false
            }
        } catch {
            self.lastError = error.localizedDescription
            if interactive {
                self.isPresentingUpdateSheet = true
            }
            return false
        }
    }

    func installAvailableUpdate() {
        guard let release = self.availableUpdate, let dmgURL = release.dmgURL, !self.isInstallingUpdate else { return }
        Task {
            await self.performInstall(release: release, dmgURL: dmgURL)
        }
    }

    private func performInstall(release: AppRelease, dmgURL: URL) async {
        self.isInstallingUpdate = true
        self.lastError = nil
        self.installProgress = 0
        self.installStatusMessage = String(localized: "Downloading \(release.title)…")

        defer {
            self.isInstallingUpdate = false
            self.installProgress = nil
        }

        do {
            let tempDMG = FileManager.default.temporaryDirectory
                .appendingPathComponent("kaset-update-\(UUID().uuidString).dmg")
            try await self.downloadFile(from: dmgURL, to: tempDMG)

            self.installStatusMessage = String(localized: "Verifying and mounting disk image…")
            let mountPoint = try await Self.attachDMG(at: tempDMG)
            defer {
                Self.detachDMG(at: mountPoint)
                try? FileManager.default.removeItem(at: tempDMG)
            }

            guard let sourceApp = Self.findAppBundle(in: mountPoint) else {
                throw UpdaterError.appNotFoundInImage
            }

            let destinationApp = Self.installDestination(matching: sourceApp.lastPathComponent)
            self.installStatusMessage = String(localized: "Installing \(release.title)…")
            try Self.replaceAppBundle(from: sourceApp, to: destinationApp)

            self.installStatusMessage = String(localized: "Relaunching Kaset Pro…")
            Self.relaunchApp(at: destinationApp)
            NSApp.terminate(nil)
        } catch {
            self.installStatusMessage = nil
            self.lastError = error.localizedDescription
        }
    }

    private func downloadFile(from url: URL, to destination: URL) async throws {
        let (bytes, response) = try await self.session.bytes(from: url)
        guard let http = response as? HTTPURLResponse, (200 ..< 300).contains(http.statusCode) else {
            throw UpdaterError.downloadFailed
        }

        let expectedLength = http.expectedContentLength
        FileManager.default.createFile(atPath: destination.path, contents: nil)
        let handle = try FileHandle(forWritingTo: destination)
        defer { try? handle.close() }

        var buffer = Data()
        buffer.reserveCapacity(65536)
        var totalReceived: Int64 = 0

        for try await byte in bytes {
            buffer.append(byte)
            if buffer.count >= 65536 {
                try handle.write(contentsOf: buffer)
                totalReceived += Int64(buffer.count)
                buffer.removeAll(keepingCapacity: true)
                if expectedLength > 0 {
                    self.installProgress = min(1, Double(totalReceived) / Double(expectedLength))
                }
            }
        }
        if !buffer.isEmpty {
            try handle.write(contentsOf: buffer)
            totalReceived += Int64(buffer.count)
            if expectedLength > 0 {
                self.installProgress = min(1, Double(totalReceived) / Double(expectedLength))
            }
        }
    }

    static func fetchReleases(from url: URL, session: URLSession = .shared) async throws -> [AppRelease] {
        var request = URLRequest(url: url, timeoutInterval: 15)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse, (200 ..< 300).contains(http.statusCode) else {
            throw UpdaterError.releaseFetchFailed
        }
        return try Self.parseReleases(from: data)
    }

    static func parseReleases(from data: Data) throws -> [AppRelease] {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let rawReleases = try decoder.decode([GitHubReleaseDTO].self, from: data)
        return rawReleases
            .filter { !$0.draft }
            .map { dto in
                let dmgAsset = Self.preferredDMGAsset(from: dto.assets)
                let title = dto.name?.trimmingCharacters(in: .whitespacesAndNewlines)
                let body = dto.body?.trimmingCharacters(in: .whitespacesAndNewlines)
                return AppRelease(
                    tagName: dto.tagName,
                    title: (title?.isEmpty == false ? title : nil) ?? dto.tagName,
                    changelog: (body?.isEmpty == false ? body : nil) ?? String(localized: "No release notes provided."),
                    publishedAt: dto.publishedAt,
                    htmlURL: URL(string: dto.htmlURL),
                    dmgURL: dmgAsset.flatMap { URL(string: $0.browserDownloadURL) },
                    dmgFileName: dmgAsset?.name,
                    dmgSize: dmgAsset?.size
                )
            }
            .sorted { $0.version > $1.version }
    }

    private static func preferredDMGAsset(from assets: [GitHubAssetDTO]) -> GitHubAssetDTO? {
        let dmgAssets = assets.filter { $0.name.lowercased().hasSuffix(".dmg") }
        return dmgAssets.first { $0.name.localizedCaseInsensitiveContains("kaset-pro") }
            ?? dmgAssets.first { $0.name.localizedCaseInsensitiveContains("kaset") }
            ?? dmgAssets.first
    }

    private static func attachDMG(at dmgURL: URL) async throws -> URL {
        try await Task.detached(priority: .userInitiated) {
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/bin/hdiutil")
            process.arguments = ["attach", dmgURL.path, "-nobrowse", "-noverify", "-noautoopen", "-plist"]
            let stdout = Pipe()
            process.standardOutput = stdout
            process.standardError = FileHandle.nullDevice
            try process.run()
            process.waitUntilExit()
            guard process.terminationStatus == 0 else {
                throw UpdaterError.mountFailed
            }
            let plistData = stdout.fileHandleForReading.readDataToEndOfFile()
            guard let plist = try PropertyListSerialization.propertyList(from: plistData, format: nil) as? [String: Any],
                  let entities = plist["system-entities"] as? [[String: Any]],
                  let mountPath = entities.compactMap({ $0["mount-point"] as? String }).first
            else {
                throw UpdaterError.mountFailed
            }
            return URL(fileURLWithPath: mountPath)
        }.value
    }

    private static func detachDMG(at mountPoint: URL) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/hdiutil")
        process.arguments = ["detach", mountPoint.path, "-force"]
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        try? process.run()
        process.waitUntilExit()
    }

    private static func findAppBundle(in directory: URL) -> URL? {
        let contents = try? FileManager.default.contentsOfDirectory(
            at: directory,
            includingPropertiesForKeys: nil,
            options: [.skipsHiddenFiles]
        )
        return contents?.first { $0.pathExtension == "app" }
    }

    private static func installDestination(matching appName: String) -> URL {
        let running = Bundle.main.bundleURL
        if running.pathExtension == "app", FileManager.default.isWritableFile(atPath: running.deletingLastPathComponent().path) {
            return running
        }
        return URL(fileURLWithPath: "/Applications").appendingPathComponent(appName)
    }

    private static func replaceAppBundle(from source: URL, to destination: URL) throws {
        let fm = FileManager.default
        let staging = destination.deletingLastPathComponent()
            .appendingPathComponent(".\(destination.lastPathComponent).staging-\(UUID().uuidString)")
        defer { try? fm.removeItem(at: staging) }

        let copy = Process()
        copy.executableURL = URL(fileURLWithPath: "/usr/bin/ditto")
        copy.arguments = [source.path, staging.path]
        try copy.run()
        copy.waitUntilExit()
        guard copy.terminationStatus == 0 else {
            throw UpdaterError.installFailed
        }

        if fm.fileExists(atPath: destination.path) {
            _ = try fm.replaceItemAt(destination, withItemAt: staging)
        } else {
            try fm.moveItem(at: staging, to: destination)
        }
    }

    private static func relaunchApp(at appURL: URL) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/open")
        process.arguments = ["-n", appURL.path]
        try? process.run()
    }
}

private enum UpdaterError: LocalizedError {
    case releaseFetchFailed
    case downloadFailed
    case mountFailed
    case appNotFoundInImage
    case installFailed

    var errorDescription: String? {
        switch self {
        case .releaseFetchFailed:
            String(localized: "Could not fetch releases from GitHub.")
        case .downloadFailed:
            String(localized: "Failed to download the update package.")
        case .mountFailed:
            String(localized: "Could not mount the downloaded disk image.")
        case .appNotFoundInImage:
            String(localized: "No application bundle was found inside the disk image.")
        case .installFailed:
            String(localized: "Could not replace the existing application bundle.")
        }
    }
}

private struct GitHubReleaseDTO: Decodable {
    let tagName: String
    let name: String?
    let body: String?
    let draft: Bool
    let publishedAt: Date?
    let htmlURL: String
    let assets: [GitHubAssetDTO]

    enum CodingKeys: String, CodingKey {
        case tagName = "tag_name"
        case name
        case body
        case draft
        case publishedAt = "published_at"
        case htmlURL = "html_url"
        case assets
    }
}

private struct GitHubAssetDTO: Decodable {
    let name: String
    let size: Int64
    let browserDownloadURL: String

    enum CodingKeys: String, CodingKey {
        case name
        case size
        case browserDownloadURL = "browser_download_url"
    }
}
