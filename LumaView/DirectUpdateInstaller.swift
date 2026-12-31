import AppKit
import CryptoKit
import Darwin
import Foundation

enum DirectUpdatePhase: String, Sendable {
    case downloading = "update.phase.downloading"
    case verifying = "update.phase.verifying"
    case extracting = "update.phase.extracting"
    case installing = "update.phase.installing"
    case restarting = "update.phase.restarting"
}

enum DirectUpdateError: String, Error, Equatable, Sendable {
    case unavailable = "update.error.generic"
    case downloadFailed = "update.error.download"
    case digestMismatch = "update.error.digest"
    case invalidBundle = "update.error.invalidBundle"
    case unsafeLocation = "update.error.unsafeLocation"
    case notWritable = "update.error.notWritable"
}

/// Downloads a verified GitHub release archive, validates the app bundle and
/// hands the final in-place replacement to a detached shell helper. The helper
/// waits for this process to exit, swaps the bundles with rollback on failure,
/// and relaunches the updated app.
@MainActor
enum DirectUpdateInstaller {
    static func install(
        update: AvailableUpdate,
        session: URLSession = .shared,
        progress: @escaping @MainActor (DirectUpdatePhase) -> Void
    ) async throws {
        guard let asset = update.installAsset,
              asset.sha256Hex != nil || update.checksumAsset != nil else {
            throw DirectUpdateError.unavailable
        }
        let fileManager = FileManager.default
        let workspace = fileManager.temporaryDirectory
            .appendingPathComponent("LumaView2-Update-\(UUID().uuidString)", isDirectory: true)
        try fileManager.createDirectory(at: workspace, withIntermediateDirectories: true)
        defer { try? fileManager.removeItem(at: workspace) }

        progress(.downloading)
        let downloaded: URL
        do {
            let (temporaryURL, response) = try await session.download(from: asset.browserDownloadURL)
            guard let response = response as? HTTPURLResponse,
                  (200..<300).contains(response.statusCode) else { throw DirectUpdateError.downloadFailed }
            downloaded = temporaryURL
        } catch let error as DirectUpdateError {
            throw error
        } catch {
            throw DirectUpdateError.downloadFailed
        }

        progress(.verifying)
        let archiveData: Data
        do { archiveData = try Data(contentsOf: downloaded) }
        catch { throw DirectUpdateError.downloadFailed }
        let expectedDigest: String
        if let apiDigest = asset.sha256Hex {
            expectedDigest = apiDigest
        } else if let checksumAsset = update.checksumAsset {
            expectedDigest = try await downloadChecksum(
                from: checksumAsset,
                expectedArchiveName: asset.name,
                session: session
            )
        } else {
            throw DirectUpdateError.unavailable
        }
        let actualDigest = SHA256.hash(data: archiveData).map { String(format: "%02x", $0) }.joined()
        guard actualDigest == expectedDigest else { throw DirectUpdateError.digestMismatch }

        progress(.extracting)
        let extracted = workspace.appendingPathComponent("Extracted", isDirectory: true)
        do {
            try fileManager.createDirectory(at: extracted, withIntermediateDirectories: true)
            _ = try run("/usr/bin/ditto", ["-x", "-k", downloaded.path, extracted.path])
        } catch {
            throw DirectUpdateError.invalidBundle
        }
        let candidate = extracted.appendingPathComponent("LumaView2.app", isDirectory: true)
        try validateCandidate(candidate, expectedVersion: update.version)

        progress(.installing)
        let target = Bundle.main.bundleURL.standardizedFileURL
        guard isValidInstallLocation(target) else { throw DirectUpdateError.unsafeLocation }
        let parent = target.deletingLastPathComponent()
        guard fileManager.isWritableFile(atPath: parent.path) else { throw DirectUpdateError.notWritable }
        let identifier = ".\(target.deletingPathExtension().lastPathComponent).Update-\(UUID().uuidString)"
        let staged = parent.appendingPathComponent("\(identifier).app", isDirectory: true)
        let backup = parent.appendingPathComponent("\(identifier).backup", isDirectory: true)
        do {
            try fileManager.copyItem(at: candidate, to: staged)
        } catch {
            throw DirectUpdateError.notWritable
        }

        let helper = fileManager.temporaryDirectory.appendingPathComponent("lumaview2-update-\(UUID().uuidString).sh")
        let script = """
        #!/bin/sh
        helper="$0"
        pid="$1"
        target="$2"
        staged="$3"
        backup="$4"
        rm -f "$helper"
        i=0
        while kill -0 "$pid" 2>/dev/null && [ "$i" -lt 100 ]; do
          sleep 0.1
          i=$((i + 1))
        done
        if kill -0 "$pid" 2>/dev/null; then
          /bin/kill -TERM "$pid" 2>/dev/null || true
          i=0
          while kill -0 "$pid" 2>/dev/null && [ "$i" -lt 30 ]; do
            sleep 0.1
            i=$((i + 1))
          done
        fi
        if kill -0 "$pid" 2>/dev/null; then
          /bin/kill -KILL "$pid" 2>/dev/null || true
          i=0
          while kill -0 "$pid" 2>/dev/null && [ "$i" -lt 30 ]; do
            sleep 0.1
            i=$((i + 1))
          done
        fi
        if kill -0 "$pid" 2>/dev/null; then
          rm -rf "$staged"
          exit 1
        fi
        if ! mv "$target" "$backup"; then
          rm -rf "$staged"
          exit 1
        fi
        if mv "$staged" "$target"; then
          /usr/bin/open -n "$target"
          i=0
          relaunched=0
          while [ "$i" -lt 30 ]; do
            sleep 0.1
            if /usr/bin/pgrep -x LumaView >/dev/null 2>&1; then
              relaunched=1
              break
            fi
            i=$((i + 1))
          done
          if [ "$relaunched" -eq 1 ]; then
            rm -rf "$backup"
            exit 0
          fi
          rm -rf "$target"
          mv "$backup" "$target" 2>/dev/null || true
          /usr/bin/open -n "$target"
        else
          mv "$backup" "$target" 2>/dev/null || true
          rm -rf "$staged"
        fi
        """
        do {
            try script.write(to: helper, atomically: true, encoding: .utf8)
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/bin/sh")
            process.arguments = [helper.path, String(ProcessInfo.processInfo.processIdentifier),
                                 target.path, staged.path, backup.path]
            process.standardInput = FileHandle.nullDevice
            process.standardOutput = FileHandle.nullDevice
            process.standardError = FileHandle.nullDevice
            try process.run()
        } catch {
            try? fileManager.removeItem(at: staged)
            throw DirectUpdateError.unavailable
        }

        progress(.restarting)
        try? await Task.sleep(nanoseconds: 250_000_000)
        // NSApplication can defer termination while a sheet is attached. The
        // helper has already started and owns recovery, so guarantee that this
        // old image exits even when graceful shutdown does not complete.
        DispatchQueue.global(qos: .userInitiated).asyncAfter(deadline: .now() + 1) {
            _exit(EXIT_SUCCESS)
        }
        NSApp.terminate(nil)
    }

    static func isValidInstallLocation(_ bundleURL: URL) -> Bool {
        guard bundleURL.pathExtension.lowercased() == "app" else { return false }
        let path = bundleURL.standardizedFileURL.path
        return !path.hasPrefix("/Volumes/") && !path.contains("/AppTranslocation/")
    }

    static func hasValidCandidateMetadata(
        bundleIdentifier: String?,
        version: String?,
        build: String?,
        expectedVersion: String,
        currentBundleIdentifier: String?,
        currentBuild: Int?
    ) -> Bool {
        let expectedVersion = expectedVersion.hasPrefix("v") ? String(expectedVersion.dropFirst()) : expectedVersion
        guard bundleIdentifier == currentBundleIdentifier,
              version == expectedVersion,
              let build, let newBuild = Int(build),
              let currentBuild, newBuild > currentBuild else { return false }
        return true
    }

    /// A checksum sidecar is trusted only after its own GitHub asset URL has
    /// passed release selection and this bounded response/format check. This is
    /// the fallback when GitHub does not expose an archive `digest` field.
    static func checksumHex(from data: Data, expectedArchiveName: String) -> String? {
        guard data.count > 0, data.count <= 4_096,
              let text = String(data: data, encoding: .utf8) else { return nil }
        let line = text.split(whereSeparator: \.isNewline).first.map(String.init)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let columns = line.split(whereSeparator: \.isWhitespace).map(String.init)
        guard let digest = columns.first, digest.count == 64,
              digest.allSatisfy(\.isHexDigit) else { return nil }
        if columns.count > 1 {
            let listedName = columns[1].hasPrefix("*") ? String(columns[1].dropFirst()) : columns[1]
            guard URL(fileURLWithPath: listedName).lastPathComponent == expectedArchiveName else {
                return nil
            }
        }
        return digest.lowercased()
    }

    private static func downloadChecksum(
        from asset: GitHubReleaseAsset,
        expectedArchiveName: String,
        session: URLSession
    ) async throws -> String {
        let data: Data
        do {
            let (responseData, response) = try await session.data(from: asset.browserDownloadURL)
            guard let response = response as? HTTPURLResponse,
                  (200..<300).contains(response.statusCode) else {
                throw DirectUpdateError.downloadFailed
            }
            data = responseData
        } catch let error as DirectUpdateError {
            throw error
        } catch {
            throw DirectUpdateError.downloadFailed
        }
        guard let checksum = checksumHex(from: data, expectedArchiveName: expectedArchiveName) else {
            throw DirectUpdateError.digestMismatch
        }
        return checksum
    }

    private static func validateCandidate(_ appURL: URL, expectedVersion: String) throws {
        let infoURL = appURL.appendingPathComponent("Contents/Info.plist")
        guard let info = NSDictionary(contentsOf: infoURL) as? [String: Any] else {
            throw DirectUpdateError.invalidBundle
        }
        let currentInfo = Bundle.main.infoDictionary ?? [:]
        guard hasValidCandidateMetadata(
            bundleIdentifier: info["CFBundleIdentifier"] as? String,
            version: info["CFBundleShortVersionString"] as? String,
            build: info["CFBundleVersion"] as? String,
            expectedVersion: expectedVersion,
            currentBundleIdentifier: currentInfo["CFBundleIdentifier"] as? String,
            currentBuild: Int(currentInfo["CFBundleVersion"] as? String ?? "")
        ) else {
            throw DirectUpdateError.invalidBundle
        }
        guard FileManager.default.isExecutableFile(atPath: appURL.appendingPathComponent("Contents/MacOS/LumaView").path) else {
            throw DirectUpdateError.invalidBundle
        }
        do {
            _ = try run("/usr/bin/codesign", ["--verify", "--deep", "--strict", appURL.path])
            let architectures = try run("/usr/bin/lipo", ["-archs", appURL.appendingPathComponent("Contents/MacOS/LumaView").path])
            guard architectures.split(whereSeparator: \.isWhitespace).contains("arm64") else {
                throw DirectUpdateError.invalidBundle
            }
        } catch let error as DirectUpdateError {
            throw error
        } catch {
            throw DirectUpdateError.invalidBundle
        }
    }

    private static func run(_ executable: String, _ arguments: [String]) throws -> String {
        let process = Process()
        let pipe = Pipe()
        process.executableURL = URL(fileURLWithPath: executable)
        process.arguments = arguments
        process.standardOutput = pipe
        process.standardError = pipe
        try process.run()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else { throw DirectUpdateError.invalidBundle }
        return String(data: pipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
    }
}
