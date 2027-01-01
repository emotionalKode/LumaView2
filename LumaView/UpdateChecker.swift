@preconcurrency import AppKit
import Foundation
import SwiftUI

/// Update metadata is deliberately kept separate from image browsing. The app
/// only asks GitHub for public release metadata; no file paths, images, or
/// other personal data are ever sent from LumaView.
struct ReleaseVersion: Comparable, Equatable, Sendable {
    let major: Int
    let minor: Int
    let patch: Int

    init?(tag: String) {
        let raw = tag.trimmingCharacters(in: .whitespacesAndNewlines)
        let version = raw.hasPrefix("v") ? String(raw.dropFirst()) : raw
        let components = version.split(separator: ".", omittingEmptySubsequences: false)
        guard components.count == 3,
              let major = Int(components[0]),
              let minor = Int(components[1]),
              let patch = Int(components[2]),
              major >= 0, minor >= 0, patch >= 0 else { return nil }
        self.major = major
        self.minor = minor
        self.patch = patch
    }

    static func < (lhs: ReleaseVersion, rhs: ReleaseVersion) -> Bool {
        (lhs.major, lhs.minor, lhs.patch) < (rhs.major, rhs.minor, rhs.patch)
    }
}

struct AvailableUpdate: Equatable, Sendable {
    let version: String
    let downloadURL: URL
    let installAsset: GitHubReleaseAsset?
    let checksumAsset: GitHubReleaseAsset?

    init(
        version: String,
        downloadURL: URL,
        installAsset: GitHubReleaseAsset?,
        checksumAsset: GitHubReleaseAsset? = nil
    ) {
        self.version = version
        self.downloadURL = downloadURL
        self.installAsset = installAsset
        self.checksumAsset = checksumAsset
    }

    /// GitHub's REST API digest is preferred when present. Releases can also
    /// provide the conventional checksum sidecar, which keeps direct updates
    /// available when an API response omits or has not populated `digest`.
    var canInstallDirectly: Bool {
        guard let installAsset else { return false }
        return installAsset.sha256Hex != nil || checksumAsset != nil
    }
}

struct GitHubReleaseAsset: Decodable, Equatable, Sendable {
    let name: String
    let browserDownloadURL: URL
    let digest: String?

    enum CodingKeys: String, CodingKey {
        case name
        case browserDownloadURL = "browser_download_url"
        case digest
    }

    var sha256Hex: String? {
        guard let digest, digest.lowercased().hasPrefix("sha256:") else { return nil }
        let hex = String(digest.dropFirst("sha256:".count)).lowercased()
        guard hex.count == 64, hex.allSatisfy(\.isHexDigit) else { return nil }
        return hex
    }
}

struct GitHubRelease: Decodable {
    let tagName: String
    let htmlURL: URL
    let draft: Bool
    let prerelease: Bool
    var assets: [GitHubReleaseAsset]? = nil

    enum CodingKeys: String, CodingKey {
        case tagName = "tag_name"
        case htmlURL = "html_url"
        case draft, prerelease, assets
    }

    func stableVersion(expectedRepositoryPath: String) -> ReleaseVersion? {
        guard !draft,
              !prerelease,
              let releaseVersion = ReleaseVersion(tag: tagName),
              htmlURL.scheme == "https",
              htmlURL.host == "github.com",
              htmlURL.port == nil, htmlURL.user == nil, htmlURL.password == nil,
              htmlURL.path.hasPrefix("/\(expectedRepositoryPath)/releases/") else { return nil }
        return releaseVersion
    }

    func update(
        newerThan installedVersion: ReleaseVersion,
        expectedRepositoryPath: String
    ) -> AvailableUpdate? {
        guard let releaseVersion = stableVersion(expectedRepositoryPath: expectedRepositoryPath),
              installedVersion < releaseVersion else { return nil }
        let assets = installAssets(for: releaseVersion, repository: expectedRepositoryPath)
        return AvailableUpdate(version: tagName, downloadURL: htmlURL,
                               installAsset: assets?.archive,
                               checksumAsset: assets?.checksum)
    }

    private func installAssets(
        for version: ReleaseVersion, repository: String
    ) -> (archive: GitHubReleaseAsset, checksum: GitHubReleaseAsset?)? {
        let versionString = "\(version.major).\(version.minor).\(version.patch)"
        let tag = "v\(versionString)"
        let expectedName = "LumaView2-\(versionString)-macOS-arm64-adhoc.zip"
        let checksumName = "\(expectedName).sha256"
        func matching(_ name: String) -> GitHubReleaseAsset? {
            let expectedPath = "/\(repository)/releases/download/\(tag)/\(name)"
            return assets?.first { asset in
                asset.name == name
                    && asset.browserDownloadURL.scheme == "https"
                    && asset.browserDownloadURL.host == "github.com"
                    && asset.browserDownloadURL.port == nil
                    && asset.browserDownloadURL.user == nil
                    && asset.browserDownloadURL.password == nil
                    && asset.browserDownloadURL.path == expectedPath
                    && asset.browserDownloadURL.query == nil
                    && asset.browserDownloadURL.fragment == nil
            }
        }
        guard let archive = matching(expectedName),
              archive.sha256Hex != nil || matching(checksumName) != nil else { return nil }
        return (archive, matching(checksumName))
    }
}

enum UpdateCheckNotice: Equatable {
    case available
    case upToDate
    case unavailable
    case downloadUnavailable
}

/// Keep these endpoints in one place. `repositorySlug` must be changed when
/// the project is published; the app validates every returned download link
/// against this exact repository before making it clickable.
enum LumaViewProjectLinks {
    static let developer = URL(string: "https://github.com/emotionalKode")!
    static let repositorySlug = "emotionalKode/LumaView2"
    static let repository = URL(string: "https://github.com/\(repositorySlug)")!
    static let issues = URL(string: "https://github.com/\(repositorySlug)/issues/new/choose")!
    static let releases = URL(string: "https://github.com/\(repositorySlug)/releases")!
    static let latestReleaseAPI = URL(string: "https://api.github.com/repos/\(repositorySlug)/releases/latest")!
    static let latestReleasePage = URL(string: "https://github.com/\(repositorySlug)/releases/latest")!
    static let upstreamRepository = URL(string: "https://github.com/ixiehao/LumaView")!
    static let upstreamDeveloper = URL(string: "https://github.com/ixiehao")!
    static let upstreamLicense = URL(string: "https://github.com/ixiehao/LumaView/blob/main/LICENSE")!

    static func website(for language: AppLanguage) -> URL {
        // The fork has no separate localized website; keep project links
        // inside the fork instead of sending users to the upstream product.
        repository
    }
}

@MainActor
final class UpdateChecker: ObservableObject {
    @Published private(set) var availableUpdate: AvailableUpdate?
    @Published private(set) var notice: UpdateCheckNotice?
    var installHandler: ((AvailableUpdate) -> Void)?

    private let session: URLSession
    private let currentVersion: ReleaseVersion
    private let releaseURL: URL
    private let expectedRepositoryPath: String
    private let defaults: UserDefaults
    private let lastCheckedDefaultsKey: String
    private let now: () -> Date
    @Published private(set) var isChecking = false
    @Published private(set) var dismissedUpdateVersion: String?
    var noticeHandler: ((UpdateCheckNotice) -> Void)?
    private var shouldAnnounceResult = false
    private(set) weak var noticeWindow: NSWindow?
    private var lastCheckedAt: Date?
    private let openURL: (URL) -> Bool
    private let quitApplication: () -> Void

    private static let checkInterval: TimeInterval = 12 * 60 * 60
    nonisolated static let defaultLastCheckedDefaultsKey = "luma.update.last-checked-at"

    init(
        currentVersion: ReleaseVersion? = nil,
        session: URLSession = .shared,
        releaseURL: URL = LumaViewProjectLinks.latestReleaseAPI,
        expectedRepositoryPath: String = LumaViewProjectLinks.repositorySlug,
        defaults: UserDefaults = .standard,
        lastCheckedDefaultsKey: String = UpdateChecker.defaultLastCheckedDefaultsKey,
        now: @escaping () -> Date = Date.init,
        openURL: ((URL) -> Bool)? = nil,
        quitApplication: (() -> Void)? = nil
    ) {
        self.currentVersion = currentVersion ?? Self.installedVersion
        self.session = session
        self.releaseURL = releaseURL
        self.expectedRepositoryPath = expectedRepositoryPath
        self.defaults = defaults
        self.lastCheckedDefaultsKey = lastCheckedDefaultsKey
        self.now = now
        self.openURL = openURL ?? { NSWorkspace.shared.open($0) }
        self.quitApplication = quitApplication ?? { NSApp.terminate(nil) }
        self.lastCheckedAt = defaults.object(forKey: lastCheckedDefaultsKey) as? Date
    }

    var hasUpdate: Bool { availableUpdate != nil }

    var showsUpdateBanner: Bool {
        availableUpdate.map { $0.version != dismissedUpdateVersion } ?? false
    }

    func dismissBanner() { dismissedUpdateVersion = availableUpdate?.version }

    func checkForUpdate(force: Bool = false, announceResult: Bool = false) async {
        if announceResult, !shouldAnnounceResult { noticeWindow = NSApp.keyWindow }
        if isChecking {
            shouldAnnounceResult = shouldAnnounceResult || announceResult
            return
        }
        if !force, let lastCheckedAt {
            let elapsed = now().timeIntervalSince(lastCheckedAt)
            if elapsed >= 0, elapsed < Self.checkInterval { return }
        }

        isChecking = true
        shouldAnnounceResult = announceResult
        var outcome: UpdateCheckNotice = .unavailable
        defer {
            let completedAt = now()
            lastCheckedAt = completedAt
            defaults.set(completedAt, forKey: lastCheckedDefaultsKey)
            isChecking = false
            let announce = shouldAnnounceResult
            shouldAnnounceResult = false
            if announce {
                notice = outcome
                noticeHandler?(outcome)
            }
        }

        // Update checks must never reuse an earlier release response while
        // GitHub is still attaching assets or populating their digests.
        var request = URLRequest(
            url: releaseURL,
            cachePolicy: .reloadIgnoringLocalCacheData,
            timeoutInterval: 10
        )
        request.setValue("no-cache", forHTTPHeaderField: "Cache-Control")
        request.setValue("LumaView2 update checker", forHTTPHeaderField: "User-Agent")
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")

        do {
            let (data, response) = try await session.data(for: request)
            if let response = response as? HTTPURLResponse, (200..<300).contains(response.statusCode),
               let release = try? JSONDecoder().decode(GitHubRelease.self, from: data),
               release.stableVersion(expectedRepositoryPath: expectedRepositoryPath) != nil {
                availableUpdate = release.update(newerThan: currentVersion, expectedRepositoryPath: expectedRepositoryPath)
                outcome = availableUpdate == nil ? .upToDate : .available
                return
            }
        } catch {
            // Try the official release-page redirect below if the API is unavailable.
        }

        // GitHub's unauthenticated API can be rate-limited independently of the
        // website. Follow only the official repository's latest-release redirect;
        // an unavailable or unexpected page is never reported as up to date.
        guard releaseURL == LumaViewProjectLinks.latestReleaseAPI,
              expectedRepositoryPath == LumaViewProjectLinks.repositorySlug else { return }
        var fallback = URLRequest(
            url: LumaViewProjectLinks.latestReleasePage,
            cachePolicy: .reloadIgnoringLocalCacheData,
            timeoutInterval: 10
        )
        fallback.httpMethod = "HEAD"
        fallback.setValue("no-cache", forHTTPHeaderField: "Cache-Control")
        fallback.setValue("LumaView2 update checker", forHTTPHeaderField: "User-Agent")
        do {
            let (_, response) = try await session.data(for: fallback)
            guard let response = response as? HTTPURLResponse, (200..<300).contains(response.statusCode),
                  let url = response.url,
                  url.scheme == "https", url.host == "github.com", url.port == nil,
                  url.user == nil, url.password == nil, url.query == nil, url.fragment == nil else { return }
            let prefix = "/\(expectedRepositoryPath)/releases/tag/"
            guard url.path.hasPrefix(prefix) else { return }
            let tag = String(url.path.dropFirst(prefix.count))
            guard !tag.contains("/"), let version = ReleaseVersion(tag: tag) else { return }
            availableUpdate = currentVersion < version
                ? AvailableUpdate(version: tag, downloadURL: url, installAsset: nil)
                : nil
            outcome = availableUpdate == nil ? .upToDate : .available
        } catch {
            // Offline or inaccessible services must not interrupt image viewing.
        }
    }

    func dismissNotice() {
        notice = nil
    }

    func installAvailableUpdate() {
        guard let update = availableUpdate, update.canInstallDirectly else { return }
        installHandler?(update)
    }

    @discardableResult
    func openDownloadPage() -> Bool {
        guard let downloadURL = availableUpdate?.downloadURL else { return false }
        guard openURL(downloadURL) else {
            notice = .downloadUnavailable
            noticeHandler?(.downloadUnavailable)
            return false
        }
        return true
    }

    @discardableResult
    func openDownloadAndQuit() -> Bool {
        guard openDownloadPage() else { return false }
        quitApplication()
        return true
    }

    /// A release can be visible through the version-only fallback just before
    /// GitHub finishes exposing its assets. Resolve that stale state once more
    /// before sending the user to the browser: if the package is now available,
    /// continue with the normal verified in-place installer.
    func resolveDeferredUpdateAndQuit() {
        guard !isChecking else { return }
        let deferredUpdate = availableUpdate
        Task { [weak self] in
            guard let self else { return }
            await checkForUpdate(force: true)
            guard let update = availableUpdate else {
                if let deferredUpdate, openURL(deferredUpdate.downloadURL) {
                    quitApplication()
                } else {
                    notice = .downloadUnavailable
                    noticeHandler?(.downloadUnavailable)
                }
                return
            }
            if update.canInstallDirectly {
                dismissBanner()
                installAvailableUpdate()
            } else {
                _ = openDownloadAndQuit()
            }
        }
    }

    private static var installedVersion: ReleaseVersion {
        let rawVersion = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
        return ReleaseVersion(tag: rawVersion ?? "0.0.0") ?? ReleaseVersion(tag: "0.0.0")!
    }
}

struct UpdateAvailableBanner: View {
    @ObservedObject var checker: UpdateChecker
    let l: L10n

    var body: some View {
        if checker.showsUpdateBanner, let update = checker.availableUpdate {
            // Buttons supply their own pointer feedback. Making the containing
            // capsule interactive would also react over its static label.
            LumaGlassSurface(role: .standard, shape: Capsule()) {
                bannerContent(
                    update: update,
                    expandsToWindow: false
                )
                .padding(.horizontal, 14)
                .frame(minHeight: 42)
            } legacy: { _ in
                bannerContent(
                    update: update,
                    expandsToWindow: true
                )
                .padding(.horizontal, 16)
                .frame(height: 42)
                .background(Color.accentColor.opacity(0.09))
                .overlay(alignment: .bottom) { Divider().opacity(0.55) }
            }
            .accessibilityElement(children: .contain)
        }
    }

    private func bannerContent(update: AvailableUpdate, expandsToWindow: Bool) -> some View {
        HStack(spacing: 10) {
            LumaMark(size: 18)
            Text(l.text("update.available", update.version))
                .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                .lineLimit(1)
            if expandsToWindow {
                Spacer(minLength: 12)
            }
            Button(l.text(update.canInstallDirectly ? "update.installNow" : "update.viewVersion")) {
                if update.canInstallDirectly {
                    checker.dismissBanner()
                    checker.installAvailableUpdate()
                } else if checker.openDownloadPage() {
                    checker.dismissBanner()
                }
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.small)
            Button(l.text("update.later")) { checker.dismissBanner() }
                .buttonStyle(.borderless).controlSize(.small)
        }
    }
}

/// One presenter for the application, including checks made with no document open.
/// Tests exercise the checker with an injected callback and never display an alert.
@MainActor
final class UpdateNoticePresenter {
    private weak var checker: UpdateChecker?
    private var presenting = false
    private var installing = false
    init(checker: UpdateChecker) {
        self.checker = checker
        checker.noticeHandler = { [weak self] notice in self?.present(notice) }
        checker.installHandler = { [weak self] update in self?.install(update) }
    }
    private func present(_ notice: UpdateCheckNotice) {
        guard let checker, !presenting else { return }
        presenting = true
        let window = checker.noticeWindow
        let update = checker.availableUpdate
        Task { @MainActor in
            // A check can finish while an Open dialog is still on screen.
            while NSApp.modalWindow != nil || window?.attachedSheet != nil {
                try? await Task.sleep(nanoseconds: 200_000_000)
            }
            let language = AppLanguage(rawValue: UserDefaults.standard.string(forKey: "luma.language") ?? "") ?? .automatic
            let l = L10n(language: language)
            let alert = NSAlert()
            alert.messageText = l.text("update.check.title")
            switch notice {
            case .available:
                if update?.canInstallDirectly == true {
                    alert.informativeText = l.text("update.available", update?.version ?? "") + "\n\n" + l.text("update.directHint")
                    alert.addButton(withTitle: l.text("update.installNow"))
                    alert.addButton(withTitle: l.text("update.later")).keyEquivalent = "\u{1b}"
                    alert.addButton(withTitle: l.text("update.viewVersion"))
                } else {
                    alert.informativeText = l.text("update.available", update?.version ?? "") + "\n\n" + l.text("update.quitHint")
                    alert.addButton(withTitle: l.text("update.viewVersion"))
                    alert.addButton(withTitle: l.text("update.later")).keyEquivalent = "\u{1b}"
                    alert.addButton(withTitle: l.text("button.downloadAndQuit"))
                }
            case .upToDate:
                alert.informativeText = l.text("update.check.upToDate")
                alert.addButton(withTitle: l.text("button.ok"))
            case .unavailable:
                alert.informativeText = l.text("update.check.unavailable")
                alert.addButton(withTitle: l.text("button.ok"))
            case .downloadUnavailable:
                alert.informativeText = l.text("update.downloadUnavailable")
                alert.addButton(withTitle: l.text("button.ok"))
            }
            checker.dismissNotice()
            let response: NSApplication.ModalResponse
            if let window, window.isVisible {
                response = await withCheckedContinuation { continuation in
                    alert.beginSheetModal(for: window) { continuation.resume(returning: $0) }
                }
            } else {
                response = alert.runModal()
            }
            presenting = false
            guard notice == .available else { return }
            if update?.canInstallDirectly == true {
                switch response {
                case .alertFirstButtonReturn:
                    checker.dismissBanner()
                    checker.installAvailableUpdate()
                case .alertSecondButtonReturn:
                    checker.dismissBanner()
                case .alertThirdButtonReturn:
                    if checker.openDownloadPage() { checker.dismissBanner() }
                default:
                    break
                }
                return
            }
            switch response {
            case .alertFirstButtonReturn:
                if checker.openDownloadPage() { checker.dismissBanner() }
            case .alertSecondButtonReturn:
                checker.dismissBanner()
            case .alertThirdButtonReturn:
                checker.resolveDeferredUpdateAndQuit()
            default:
                break
            }
        }
    }

    private func install(_ update: AvailableUpdate) {
        guard !installing else { return }
        installing = true
        let language = AppLanguage(rawValue: UserDefaults.standard.string(forKey: "luma.language") ?? "") ?? .automatic
        let l = L10n(language: language)
        let panel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 340, height: 104),
            styleMask: [.titled], backing: .buffered, defer: false
        )
        panel.title = l.text("update.installingTitle")
        panel.isReleasedWhenClosed = false
        let label = NSTextField(labelWithString: l.text(DirectUpdatePhase.downloading.rawValue))
        label.frame = NSRect(x: 54, y: 42, width: 260, height: 24)
        let spinner = NSProgressIndicator(frame: NSRect(x: 22, y: 42, width: 20, height: 20))
        spinner.style = .spinning
        spinner.controlSize = .small
        spinner.startAnimation(nil)
        panel.contentView?.addSubview(spinner)
        panel.contentView?.addSubview(label)
        let host = checker?.noticeWindow
        if let host, host.isVisible {
            host.beginSheet(panel)
        } else {
            panel.center()
            panel.makeKeyAndOrderFront(nil)
        }
        Task { @MainActor in
            do {
                try await DirectUpdateInstaller.install(update: update) { phase in
                    label.stringValue = l.text(phase.rawValue)
                }
            } catch {
                if let host, host.isVisible, host.attachedSheet === panel {
                    host.endSheet(panel)
                } else {
                    panel.orderOut(nil)
                }
                installing = false
                let key = (error as? DirectUpdateError)?.rawValue ?? DirectUpdateError.unavailable.rawValue
                let failure = NSAlert()
                failure.messageText = l.text("update.failedTitle")
                failure.informativeText = l.text(key)
                failure.addButton(withTitle: l.text("button.ok"))
                if let host, host.isVisible {
                    failure.beginSheetModal(for: host, completionHandler: nil)
                } else {
                    failure.runModal()
                }
            }
        }
    }
}
