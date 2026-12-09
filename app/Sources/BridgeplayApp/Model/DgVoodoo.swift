// dgVoodoo2 (dege.fw.hu/dgVoodoo2, freeware by Dege): D3D8/9, DirectDraw and Glide on Direct3D 11,
// which DXMT or D3DMetal then runs. Its readme forbids bundling it in launchers, so Bridgeplay
// ships none of it: the user downloads the official zip from the author's GitHub release, and the
// app picks it up from Downloads (the zip, or the folder Safari unpacks it into), checks every
// file against the pins of a known release, and lays the DLLs into each engine's
// lib/notproton-backends/dgvoodoo. A game opts in with DGVOODOO=1 (docs/GAMEFIXES.md).

import Foundation

enum DgVoodoo {

    struct Release: Sendable {
        let version: String
        // The name of the official zip, without .zip.
        let stem: String
        // Path inside the zip -> sha256.
        let files: [String: String]
    }

    static let releasePage = URL(string: "https://github.com/dege-diosg/dgVoodoo2/releases/latest")!

    static let known: [Release] = [
        Release(version: "2.87.6", stem: "dgVoodoo2_87_6", files: [
            "MS/x86/D3D8.dll": "25a0ceeb85fcc4675c6f964442eecc14fedd504effd39c931a627249ad4685e2",
            "MS/x86/D3D9.dll": "060cb161eb7a0c608a520185f0b334db325ad71d69016bc26060c9d5b9651f7d",
            "MS/x86/D3DImm.dll": "85aa1d15d6880dbe927458f6a045a631264ba128528010b7296ec5c3a640e0ac",
            "MS/x86/DDraw.dll": "f68cd82bfb585c9b6676c6282b0fac713c9567eae624bc991c5bcfe5881c7bef",
            "MS/x64/D3D9.dll": "4eea9c105fb43aab91a381dec88a42fa9dc62c283a76e222c74e5ccf4e4c956a",
            "3Dfx/x86/Glide.dll": "fef4ec7e871636d5eef7c3def8b73aa2d42660620c5ef649507ffd7df267d7b0",
            "3Dfx/x86/Glide2x.dll": "e629a3a1c82d7fa72fb3c264805c2bc1eb193430ed9483e91ab1db902307c637",
            "3Dfx/x86/Glide3x.dll": "a7038f011f1788ad3828192ee4833221927e8bf9ea90c2329de8ffd9d629d343",
        ]),
    ]

    static let backendFolder = "dgvoodoo"
    static let confName = "dgVoodoo.conf"

    // Where the checked copy lives, so a reinstalled engine gets it again.
    static var store: URL { SupportPaths.support.appending(path: backendFolder, directoryHint: .isDirectory) }
    static var versionFile: URL { store.appending(path: "VERSION") }

    static var installedVersion: String? {
        (try? String(contentsOf: versionFile, encoding: .utf8))?
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .nilIfEmpty
    }

    // Lower-case names, the way compat_run.sh's backend_dlls reads them, so a case-sensitive
    // volume finds them too.
    static func installedName(of path: String) -> String {
        let arch = path.contains("/x64/") ? "x86_64-windows" : "i386-windows"
        return "\(arch)/\(path.split(separator: "/").last!.lowercased())"
    }

    // A known release in Downloads: an unpacked folder first, then the zip.
    static func findDownload(in downloads: URL = SupportPaths.home.appending(path: "Downloads")) -> URL? {
        let fm = FileManager.default
        for release in known {
            let folder = downloads.appending(path: release.stem, directoryHint: .isDirectory)
            if fm.fileExists(atPath: folder.appending(path: "MS/x86/D3D9.dll").path(percentEncoded: false)) {
                return folder
            }
            let zip = downloads.appending(path: "\(release.stem).zip")
            if fm.fileExists(atPath: zip.path(percentEncoded: false)) { return zip }
        }
        return nil
    }

    enum Failure: Error, LocalizedError {
        case unpack(String)
        case unknown
        var errorDescription: String? {
            switch self {
            case .unpack(let detail): String(localized: "Bridgeplay could not unpack dgVoodoo2: \(detail)")
            case .unknown: String(localized: "This is not an official dgVoodoo2 release Bridgeplay knows. Download it again from the link.")
            }
        }
    }

    // Checks a downloaded zip or folder, keeps a copy in the store and lays it into every engine.
    @discardableResult
    static func install(
        from download: URL, engines: URL = SupportPaths.engines, runners: URL = SupportPaths.runners
    ) throws -> Release {
        let fm = FileManager.default
        var tree = download
        var scratch: URL?
        defer { if let scratch { try? fm.removeItem(at: scratch) } }
        if download.pathExtension.lowercased() == "zip" {
            let unpacked = fm.temporaryDirectory.appending(path: "bridgeplay-dgvoodoo-\(UUID().uuidString)")
            try fm.createDirectory(at: unpacked, withIntermediateDirectories: true)
            scratch = unpacked
            let result = try Shell.run("/usr/bin/ditto", [
                "-x", "-k", download.path(percentEncoded: false), unpacked.path(percentEncoded: false),
            ])
            guard result.status == 0 else {
                throw Failure.unpack(result.stderr.trimmingCharacters(in: .whitespacesAndNewlines))
            }
            tree = unpacked
        }
        guard let release = known.first(where: { release in
            release.files.allSatisfy { Digest.sha256IfPresent(tree.appending(path: $0.key)) == $0.value }
        }) else {
            AppLog.note("dgVoodoo2: \(download.lastPathComponent) matches no known release")
            throw Failure.unknown
        }

        let staging = SupportPaths.support.appending(path: ".\(backendFolder).new", directoryHint: .isDirectory)
        try? fm.removeItem(at: staging)
        try fm.createDirectory(at: staging, withIntermediateDirectories: true)
        for path in release.files.keys.sorted() {
            let destination = staging.appending(path: installedName(of: path))
            try fm.createDirectory(at: destination.deletingLastPathComponent(), withIntermediateDirectories: true)
            try fm.copyItem(at: tree.appending(path: path), to: destination)
        }
        let conf = try String(contentsOf: tree.appending(path: confName), encoding: .utf8)
        try Data(configured(conf).utf8).write(to: staging.appending(path: confName))
        try Data("\(release.version)\n".utf8).write(to: staging.appending(path: "VERSION"))
        try? fm.removeItem(at: store)
        try fm.moveItem(at: staging, to: store)
        AppLog.note("dgVoodoo2 \(release.version) installed from \(download.lastPathComponent)")
        layOutEverywhere(engines: engines, runners: runners)
        return release
    }

    // The release's own conf with three changes: Direct3D 11 at feature level 11.0 (what DXMT
    // and D3DMetal give), and no watermarks.
    static func configured(_ conf: String) -> String {
        let changes = [
            "OutputAPI": "d3d11_fl11_0",
            "dgVoodooWatermark": "false",
            "3DfxWatermark": "false",
        ]
        return conf.components(separatedBy: "\n").map { line in
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            guard !trimmed.hasPrefix(";"), let eq = trimmed.firstIndex(of: "=") else { return line }
            let key = trimmed[..<eq].trimmingCharacters(in: .whitespaces)
            guard let value = changes[key] else { return line }
            return "\(trimmed[..<eq])= \(value)\(line.hasSuffix("\r") ? "\r" : "")"
        }.joined(separator: "\n")
    }

    // Copies the store into one engine root. Nothing when dgVoodoo2 is not installed or the
    // engine has no backends folder (CrossOver).
    static func layOut(root: URL) {
        let fm = FileManager.default
        let backends = root.appending(path: FreeEngine.backendsDirectory, directoryHint: .isDirectory)
        guard installedVersion != nil, fm.fileExists(atPath: backends.path(percentEncoded: false)) else { return }
        let target = backends.appending(path: backendFolder, directoryHint: .isDirectory)
        let staging = backends.appending(path: ".\(backendFolder).new", directoryHint: .isDirectory)
        do {
            try? fm.removeItem(at: staging)
            try fm.copyItem(at: store, to: staging)
            try? fm.removeItem(at: target)
            try fm.moveItem(at: staging, to: target)
        } catch {
            try? fm.removeItem(at: staging)
            AppLog.note("dgVoodoo2: could not lay it into \(root.path(percentEncoded: false)): \(error.localizedDescription)")
        }
    }

    // Every engine bundle, and every runner clone made from one: games run from the clone.
    static func layOutEverywhere(engines: URL = SupportPaths.engines, runners: URL = SupportPaths.runners) {
        let fm = FileManager.default
        let bundles = (try? fm.contentsOfDirectory(
            at: engines, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles])) ?? []
        for bundle in bundles where bundle.pathExtension == "app" {
            layOut(root: SupportPaths.crossOverRoot(inBundle: bundle))
        }
        let clones = (try? fm.contentsOfDirectory(
            at: runners, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles])) ?? []
        for clone in clones where clone.lastPathComponent.hasPrefix("crossover-") {
            layOut(root: clone.appending(path: "CrossOver", directoryHint: .isDirectory))
        }
    }
}

private extension String {
    var nilIfEmpty: String? { isEmpty ? nil : self }
}
