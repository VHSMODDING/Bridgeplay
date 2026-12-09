// Downloads a free WineHQ build and lays it out like a CrossOver bundle, so the
// rest of the runner setup treats it as just another source to clone from.

import Foundation

struct FreeEngineRelease: Sendable {
    let build: String
    let archive: String
    let sha256: String
    let bases: [URL]
    let bundleName: String
    // Path of the Wine tree inside the archive.
    let wineTree: String
    let renderer: RendererRelease
    // sha256 of the winemac.so Bridgeplay ships for this build (winemac-patch/), which
    // exports the macdrv entry points DXMT needs to put Metal into a window.
    let macDriver: String
    // arch/file -> sha256 of Wine's own file, which stays in lib/wine untouched.
    let stock: [String: String]
    // DXVK-macOS, staged beside DXMT for games that do better on it.
    let dxvk: BackendRelease
}

// DXMT replaces Wine's own D3D10/11 and DXGI. Wine's wined3d goes through macOS
// OpenGL 4.1, which tops out below feature level 11 and so fails any Unreal or
// Unity game that needs it, and DXVK pays for a second translation through
// MoltenVK. DXMT goes to Metal directly, the way D3DMetal does. Both free engines take
// the same build: the official DXMT v0.81 release (https://github.com/3Shain/dxmt/releases/tag/v0.81),
// LGPL-2.1-or-later (v0.80 was the last MIT release), downloaded as published; docs/DXMT.md.
struct RendererRelease: Sendable {
    let name: String
    let archive: String
    let sha256: String
    let bases: [URL]
    let tree: String
    // Path inside the archive tree -> sha256 as shipped. The winemetal pair goes into
    // lib/wine, where the unix half and its PE stub are found by the loader; the D3D DLLs
    // go to FreeEngine.dxmtDirectory, so lib/wine keeps Wine's own.
    let files: [String: String]
    // The D3D DLLs again, path -> sha256 once FreeEngine.stripBuiltinMarker has run. The
    // launcher copies them into a prefix as natives, and Wine swaps any file carrying the
    // builtin marker for the lib/wine builtin of the same name (load_builtin in
    // dlls/ntdll/unix/loader.c), which would quietly run wined3d instead of DXMT.
    let natives: [String: String]

    static func isWinemetal(_ path: String) -> Bool {
        path.hasSuffix("/winemetal.dll") || path.hasSuffix("/winemetal.so")
    }

    func installPath(of path: String) -> String {
        Self.isWinemetal(path) ? "lib/wine/\(path)" : "\(FreeEngine.dxmtDirectory)/\(path)"
    }

    // The sha256 the file has once installed: the winemetal pair as shipped, the D3D DLLs
    // with the builtin marker stripped.
    func installedHash(of path: String) -> String? {
        Self.isWinemetal(path) ? files[path] : natives[path]
    }
}

// A set of D3D DLLs the launcher can swap in per game. Nothing here is loaded by default.
struct BackendRelease: Sendable {
    let name: String
    let archive: String
    let sha256: String
    let bases: [URL]
    let tree: String
    // Path inside the archive tree -> sha256, installed at FreeEngine.dxvkDirectory/<path>.
    let files: [String: String]
}

enum FreeEngine {

    static let step = "Download free Wine engine"

    // A free engine's build id starts with its family: "winecx-11.17".
    static let families = ["winecx": "WineCX", "winehq": "WineHQ"]

    static func family(ofBuild id: String) -> String? {
        id.split(separator: "-", maxSplits: 1).first.flatMap { families[String($0)] }
    }

    // Gcenx's WineHQ packages. 11.15 is the Wine the bridge components are built
    // against (bridge/setup-wine-tree.sh), so the unix halves speak its protocol.
    static let current = FreeEngineRelease(
        build: "winehq-11.15",
        // Gcenx renamed the asset from wine-devel-11.15-osx64.tar.xz; the bytes are the same.
        archive: "wine-devel-11.15-macos-x64.tar.xz",
        sha256: "3f8e89a4874953a69e7be3dcdcc262d0346e462a9374bd116770fffb9e2a99d2",
        bases: [URL(string: "https://github.com/Gcenx/macOS_Wine_builds/releases/download/11.15")!],
        bundleName: "WineHQ 11.15.app",
        wineTree: "Wine Devel.app/Contents/Resources/wine",
        renderer: dxmt,
        macDriver: "ca90f3d438e4f678530e7ae7407ab034da31da9fd422d9a1c1f0fd38c4460123",
        stock: [
            "x86_64-windows/d3d10core.dll": "ff08e21a331e4160779ae140b0fd67c25f1557803b0f865467025a55e6133800",
            "x86_64-windows/d3d11.dll": "66d08df71bdb897b55d6f5d12f44b90846dec362641baab2100c0cdf6615c809",
            "x86_64-windows/d3d12.dll": "7dfa70d5b9ac50541c81801d8539be4cd31f37079ea1d93a495fe70c93f95d9a",
            "x86_64-windows/dxgi.dll": "ed8d22612d121415063e54283e7284ae294a07a6b6d83b65dcd91abaadde2e49",
            "i386-windows/d3d10core.dll": "7f9d10eaf361d7d7ad0a76fcedda037014184df9abe3ef0a65c4966a74bcd98d",
            "i386-windows/d3d11.dll": "9f7a4f6ed76c75e902b8f27c45ba9a8d7cadb3205d3e4ab16a6f8a29aedfd30e",
            "i386-windows/d3d12.dll": "501a94c7f2689f996b658ceee101b5b7bd44845dfc53a9336b4ece848ed343e1",
            "i386-windows/dxgi.dll": "5e7310cc1c80650a467a4022e924d34ec07ce58933383ad06f530a61c82afc9d",
        ],
        // Gcenx's repack carries d3d10core and d3d11 only: it drops dxgi and d3d9 as
        // unwanted on macOS, so DXVK games run on Wine's stock dxgi.
        dxvk: BackendRelease(
            name: "DXVK-macOS 1.10.3",
            archive: "dxvk-macOS-async-v1.10.3-20230507-repack-builtin.tar.gz",
            sha256: "810b1e5caf8ce975b784fae866a130ad23fa0ea233b0e5609cbc4a45f3ef6f00",
            bases: [URL(string: "https://github.com/Gcenx/DXVK-macOS/releases/download/v1.10.3-20230507-repack")!],
            tree: "dxvk-macOS-async-v1.10.3-20230507-repack-builtin",
            files: [
                "x86_64-windows/d3d10core.dll": "225562562050d9fae1d4d5d2ca0537020bac268c80dec9aa0633dc0d338a2840",
                "x86_64-windows/d3d11.dll": "173980cb6c51fdd53dc37b9a17f0de7c5dfdebda18f52059aa7d5a6f1871299c",
                "i386-windows/d3d10core.dll": "9e0202437af13a6d0acdb992954321f00a641b2eb98897908c41635ffddc1fc8",
                "i386-windows/d3d11.dll": "2173b081a8660dd70a089dac875a829da6cd1a6230b23fd1daa2a7d7baa1cb03",
            ]
        )
    )

    // Shared by both free engines. Hosted on Bridgeplay's own release, since upstream
    // publishes no build of master; the per-file hashes are in docs/DXMT.md. d3d12.dll
    // (x86_64-windows-d3d12/ in the tarball) is the unfinished backend and is never staged.
    // DXMT v0.81, the official release tarball from 3Shain/dxmt (docs/DXMT.md).
    static let dxmt = RendererRelease(
        name: "DXMT 0.81",
        archive: "dxmt-v0.81.tar.gz",
        sha256: "476e59eccd974c3dc74510ea8a9d8d923684414ff1a67c3c76d919cc05eccbe3",
        bases: [URL(string: "https://github.com/3Shain/dxmt/releases/download/v0.81")!],
        tree: "v0.81",
        // nvapi64 and nvngx are left out: they only serve DLSS to MetalFX, and an
        // nvapi that answers makes some games take NVIDIA-only paths.
        files: [
            "x86_64-unix/winemetal.so": "e45f6c936ac61e241c40b86a49f1ac59706de68bb392b32d5be5b8e1ed585ca0",
            "x86_64-windows/d3d10core.dll": "b1ae6d474e8dacae443d3d1ce66e8750238dcb2ff941f19876e9904f2ca63664",
            "x86_64-windows/d3d11.dll": "f7a88e0c970063bc5919966e6831ae24a000242c0e4591a2770a07c69ae72dbe",
            "x86_64-windows/dxgi.dll": "92ed6ac27f7c8de575aae0f947df63c7b006b8530ea6cec325f31711af5c21a2",
            "x86_64-windows/winemetal.dll": "41b5e68aaed2b8625e096faefa6e10aa8a9461b31747232be9cfe968442dbb77",
            "i386-windows/d3d10core.dll": "766898c9b753f1a6954acbb0214b1148f22ec17e4c677864ed1e6067938d39b0",
            "i386-windows/d3d11.dll": "fe3e53aa41229a83e3d7bbc731d1daf66567f54d9aaa0d010e42f140ece2df39",
            "i386-windows/dxgi.dll": "d684a8a3f5f42e97a02fa20edf683b2d89cce6a51178cd9b78e127373d1238f6",
            "i386-windows/winemetal.dll": "de86739f50bf29788bdfc276810369caf3bfe16d0453985d2191500c3e3ebc4a",
        ],
        natives: [
            "x86_64-windows/d3d10core.dll": "0dd47c391e2cac1b63583289aa1bddf0331b556c0aabcc82de8c703cc38f865b",
            "x86_64-windows/d3d11.dll": "9ebeadde088faab46ec2f8d50e881a306b139e3b576febabd0d567268523db6f",
            "x86_64-windows/dxgi.dll": "737ef957561c3d233f1e6c35d908c434dbdf5621fc6a1134b8299cca37d9c122",
            "i386-windows/d3d10core.dll": "14dde64ac7dbe208a793e34496eded24dbb13cb61b66cdff821a827f64899164",
            "i386-windows/d3d11.dll": "e81197ee0b5d685f1e81d7f129a75f9b66a9db887ac2d420cc7ad4e2013d7200",
            "i386-windows/dxgi.dll": "4971bd649d7a8a0ec67d8023e444e35a4fb72b64e5ca1bdb10ff0e284164d03a",
        ]
    )

    // DXVK 3.2.1 with D3D8/9/10/11 and the MoltenVK 1.4.3 it needs, both from MetalVulkan v9.2
    // (github.com/metalsharp/MetalVulkan), unmodified, repacked as tar.gz on this fork's
    // release because macOS's tar has no zstd. The WineCX engines' dxvk backend. The DLLs carry
    // no builtin marker. compat_run.sh points win32u at moltenvk/libMoltenVK.dylib through
    // CX_LIBVULKAN on that backend only; without MetalVulkan's metalvulkan.dll, DXVK uses
    // Wine's Vulkan, so that is the MoltenVK it gets. ddraw (d7vk) is left out.
    static let dxvkMetalVulkan = BackendRelease(
        name: "DXVK 3.2.1 (MetalVulkan 9.2)",
        archive: "dxvk-metalvulkan-v9.2.tar.gz",
        sha256: "d7fcf754885bc3879a1d13bd5ba6d38f3dc7b151bf16a1bf56bddc6d2901c672",
        bases: [URL(string: "https://github.com/VHSMODDING/Bridgeplay-for-Sequoia/releases/download/dxvk-metalvulkan-v9.2")!],
        tree: "dxvk-metalvulkan-v9.2",
        files: [
            "x86_64-windows/d3d8.dll": "bd75b10e3b57583cb29b922d74f223046b32a02cc1d087347b379015b8989c28",
            "x86_64-windows/d3d9.dll": "18a6ad79e2a00dcc097c09620822839e81a2abfa7191dcd8d8832bc0c77ba69f",
            "x86_64-windows/d3d10core.dll": "9521839dff97618cf242dc99214b700feddb17e0975c997dbadbeb494d92d6c7",
            "x86_64-windows/d3d11.dll": "f4f9af58073cc0d56f8bf93913d64fe8eeb3d2f369249b58d2ac16fc29039a44",
            "x86_64-windows/dxgi.dll": "985fdd5697781b19fc89933a7fbc01a0804fea79518a8d0353db1fac2c250741",
            "i386-windows/d3d8.dll": "2cd1d0249b1d14022e1518ad51f3bc1f7482845c6ebf025c5a471b0bbc280452",
            "i386-windows/d3d9.dll": "392d8dc7cfc3d0b40946c8bdc13a82423133850a9cdde8c0d49012adbb6288d4",
            "i386-windows/d3d10core.dll": "097e69b1176ba29b7d6fb512cac29159316c149328c7098a5baa23f8048dc53b",
            "i386-windows/d3d11.dll": "a417e7318feef8c9fd973edb3fed27c8d1f013d60ca0d0b0ec433c8d1fb2976a",
            "i386-windows/dxgi.dll": "e77d0082d11067628d5601766787f77a1ddf1d69e6c3629da4b540c51454093f",
            "moltenvk/libMoltenVK.dylib": "3d6961348f9f73809064b815096bb36347de025beaaade11b88fdcca05f5d4e5",
            "moltenvk/LICENSE.MoltenVK": "cfc7749b96f63bd31c3c42b5c471bf756814053e847c10f3eb003417bc523d30",
            "LICENSE.dxvk": "a5cb1a6ded7d2d7e92d550ba28edd21be2d1d4044662b399887351023e30ce64",
            "LICENSE.dxbc-spirv": "0f8a5e687bea942a30a8e39b9915294fbe44eca866e71307a9b7083ee0e69ad8",
        ]
    )

    static let macDriverPath = "lib/wine/x86_64-unix/winemac.so"

    // Wine keeps its own dxgi, d3d11 and d3d10core in lib/wine. The launcher picks a
    // backend per game from these, so no game is forced onto one by the engine itself.
    static let backendsDirectory = "lib/notproton-backends"
    static let dxmtDirectory = "\(backendsDirectory)/dxmt"
    static let dxvkDirectory = "\(backendsDirectory)/dxvk"

    static var downloads: URL {
        SupportPaths.home.appending(path: "Library/Caches/\(SupportPaths.supportDirName)/engines")
    }

    static func bundle(for release: FreeEngineRelease = current, engines: URL = SupportPaths.engines) -> URL {
        engines.appending(path: release.bundleName, directoryHint: .isDirectory)
    }

    static func isInstalled(_ release: FreeEngineRelease = current, engines: URL = SupportPaths.engines) -> Bool {
        let install = CrossOverSource.inspect(bundle: bundle(for: release, engines: engines))
        guard case .supported(let build) = install.support, build.id == release.build else { return false }
        return hasRenderer(root: install.crossOverRoot, release: release)
    }

    // Every file the engine should carry, relative to its root, with its sha256: Wine's
    // stock D3D DLLs, DXMT's winemetal pair, both backends and the patched winemac.so.
    static func expectedFiles(_ release: FreeEngineRelease = current) -> [String: String] {
        var table: [String: String] = [macDriverPath: release.macDriver]
        for (path, hash) in release.stock { table["lib/wine/\(path)"] = hash }
        for path in release.renderer.files.keys {
            table[release.renderer.installPath(of: path)] = release.renderer.installedHash(of: path)
        }
        for (path, hash) in release.dxvk.files { table["\(dxvkDirectory)/\(path)"] = hash }
        return table
    }

    // Files that are absent or differ from the pinned hash.
    static func layoutProblems(root: URL, release: FreeEngineRelease = current) -> [String] {
        expectedFiles(release).filter { path, hash in
            !SignedPin.matches(root.appending(path: path), sha256: hash)
        }.keys.sorted()
    }

    // An engine unpacked before the backends were split out still runs, but it needs
    // the new layout before the launcher can choose a renderer per game.
    static func hasRenderer(root: URL, release: FreeEngineRelease = current) -> Bool {
        layoutProblems(root: root, release: release).isEmpty
    }

    // The first layout baked DXMT's dxgi, d3d11 and d3d10core over Wine's in lib/wine.
    static func hasLegacyLayout(root: URL, release: FreeEngineRelease = current) -> Bool {
        release.renderer.files.contains { path, hash in
            !RendererRelease.isWinemetal(path)
                && Digest.sha256IfPresent(root.appending(path: "lib/wine/\(path)")) == hash
        }
    }

    // Upstream Wine hides the macdrv functions DXMT looks up, so without this DXMT can
    // create a device but no swapchain, and games abort on their first window.
    static func installMacDriver(root: URL, release: FreeEngineRelease) throws {
        try installMacDriver(root: root, build: release.build, sha256: release.macDriver, step: step)
    }

    // Puts the bundled winemac-<build>.so, checked against its pin, over the engine's own.
    static func installMacDriver(root: URL, build: String, sha256: String, step: String) throws {
        guard let source = Bundle.module.url(forResource: "winemac-\(build)", withExtension: "so"),
              SignedPin.matches(source, sha256: sha256)
        else {
            throw StepFailure(step: step, detail: "Bridgeplay is missing its winemac.so for \(build).")
        }
        let destination = root.appending(path: macDriverPath)
        try? FileManager.default.removeItem(at: destination)
        try FileManager.default.copyItem(at: source, to: destination)
    }

    enum Phase: Sendable {
        case downloading(PinnedDownload.Progress)
        case unpacking

        var label: String {
            switch self {
            case .downloading(let progress): progress.label
            case .unpacking: "Unpacking Wine"
            }
        }
    }

    static func install(
        _ release: FreeEngineRelease = current,
        engines: URL = SupportPaths.engines,
        report: @escaping @Sendable (Phase) -> Void = { _ in }
    ) async throws -> CrossOverInstall {
        let archive = try await PinnedDownload.obtain(
            file: release.archive, sha256: release.sha256, bases: release.bases,
            into: downloads, step: step, from: "GitHub",
            report: { report(.downloading($0)) }
        )
        let renderer = try await PinnedDownload.obtain(
            file: release.renderer.archive, sha256: release.renderer.sha256, bases: release.renderer.bases,
            into: downloads, step: step, from: "GitHub",
            report: { report(.downloading($0)) }
        )
        let dxvk = try await PinnedDownload.obtain(
            file: release.dxvk.archive, sha256: release.dxvk.sha256, bases: release.dxvk.bases,
            into: downloads, step: step, from: "GitHub",
            report: { report(.downloading($0)) }
        )
        report(.unpacking)
        // The engine is always rebuilt from the pinned archives, so an engine from the
        // first layout (DXMT over Wine's DLLs) is replaced rather than patched in place.
        return try unpack(archive, renderer: renderer, dxvk: dxvk, release: release, engines: engines)
    }

    static func unpack(
        _ archive: URL, renderer: URL?, dxvk: URL? = nil, release: FreeEngineRelease, engines: URL
    ) throws -> CrossOverInstall {
        let fm = FileManager.default
        let target = bundle(for: release, engines: engines)
        let staging = engines.appending(path: ".\(release.bundleName).new", directoryHint: .isDirectory)
        try? fm.removeItem(at: staging)
        try fm.createDirectory(at: staging, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: staging) }

        let extracted = staging.appending(path: "extract", directoryHint: .isDirectory)
        try fm.createDirectory(at: extracted, withIntermediateDirectories: true)
        try untar(archive, into: extracted)

        let wine = extracted.appending(path: release.wineTree, directoryHint: .isDirectory)
        guard fm.fileExists(atPath: wine.appending(path: "lib/wine").path(percentEncoded: false)) else {
            throw StepFailure(step: step, detail: "\(release.archive) has no Wine tree at \(release.wineTree).")
        }

        let shaped = staging.appending(path: release.bundleName, directoryHint: .isDirectory)
        let root = SupportPaths.crossOverRoot(inBundle: shaped)
        try fm.createDirectory(at: root.deletingLastPathComponent(), withIntermediateDirectories: true)
        try fm.moveItem(at: wine, to: root)

        if let renderer {
            try untar(renderer, into: extracted)
            let tree = extracted.appending(path: release.renderer.tree, directoryHint: .isDirectory)
            try installRenderer(release.renderer, from: tree, root: root, step: step)
            try installMacDriver(root: root, release: release)
        }

        if let dxvk {
            try untar(dxvk, into: extracted)
            let tree = extracted.appending(path: release.dxvk.tree, directoryHint: .isDirectory)
            for (path, hash) in release.dxvk.files.sorted(by: { $0.key < $1.key }) {
                let source = tree.appending(path: path)
                guard Digest.sha256IfPresent(source) == hash else {
                    throw StepFailure(step: step, detail: "\(release.dxvk.archive) has no pinned \(path).")
                }
                try place(source, at: root.appending(path: "\(dxvkDirectory)/\(path)"))
            }
        }

        // WineHQ already keeps its unix loader beside the unix libraries, where
        // CrossOver keeps its own, so the Wine tree needs no reshaping inside.
        let info: [String: Any] = [
            "CFBundleIdentifier": "org.winehq.wine.notproton",
            "CFBundleName": release.bundleName.replacingOccurrences(of: ".app", with: ""),
            "CFBundleShortVersionString": release.build.replacingOccurrences(of: "winehq-", with: ""),
            "CFBundleVersion": release.build,
        ]
        let plist = try PropertyListSerialization.data(fromPropertyList: info, format: .xml, options: 0)
        try plist.write(to: shaped.appending(path: "Contents/Info.plist"))
        try RunnerInstaller.clearQuarantine(at: shaped)

        let install = CrossOverSource.inspect(bundle: shaped)
        guard case .supported(let build) = install.support, build.id == release.build else {
            throw StepFailure(
                step: step,
                detail: "The unpacked Wine loader is not the \(release.build) build Bridgeplay was made for."
            )
        }
        DgVoodoo.layOut(root: install.crossOverRoot)

        try fm.createDirectory(at: engines, withIntermediateDirectories: true)
        if fm.fileExists(atPath: target.path(percentEncoded: false)) {
            try fm.removeItem(at: target)
        }
        try fm.moveItem(at: shaped, to: target)
        return CrossOverSource.inspect(bundle: target)
    }

    // Lays the renderer out under root: the winemetal pair as shipped into lib/wine, the
    // D3D DLLs with the builtin marker stripped into dxmtDirectory. Every file is checked
    // against its pin before and after, so a winemetal from another build never lands
    // beside these DLLs (they share one unix-call table).
    static func installRenderer(_ renderer: RendererRelease, from tree: URL, root: URL, step: String) throws {
        for (path, hash) in renderer.files.sorted(by: { $0.key < $1.key }) {
            let source = tree.appending(path: path)
            guard Digest.sha256IfPresent(source) == hash else {
                throw StepFailure(step: step, detail: "\(renderer.archive) has no pinned \(path).")
            }
            let destination = root.appending(path: renderer.installPath(of: path))
            if RendererRelease.isWinemetal(path) {
                try place(source, at: destination)
                continue
            }
            var image = try Data(contentsOf: source)
            try stripBuiltinMarker(&image)
            guard Digest.sha256(of: image) == renderer.natives[path] else {
                throw StepFailure(step: step, detail: "\(path) from \(renderer.archive) does not match its native pin.")
            }
            try FileManager.default.createDirectory(
                at: destination.deletingLastPathComponent(), withIntermediateDirectories: true)
            try? FileManager.default.removeItem(at: destination)
            try image.write(to: destination)
        }
    }

    static let builtinMarker = Array("Wine builtin DLL".utf8) + [0]
    // The bytes winecx-gptk writes over the marker (a plain DOS stub), so DXMT 0.80 stripped
    // here hashes the same as the copy in the WineCX archive.
    static let dosStub: [UInt8] = [0x0e, 0x1f, 0xba, 0x0e, 0x00, 0xb4, 0x09, 0xcd,
                                   0x21, 0xb8, 0x01, 0x4c, 0xcd, 0x21, 0x90, 0x90]

    // Wine reads the 17 bytes at 0x40 as the builtin marker. Without it the DLL is an
    // ordinary native, which is what a per-game backend in a prefix has to be.
    static func stripBuiltinMarker(_ image: inout Data) throws {
        let start = image.startIndex
        guard image.count > 0x51, image[start] == 0x4d, image[start + 1] == 0x5a,
              Array(image[(start + 0x40) ..< (start + 0x51)]) == builtinMarker
        else {
            throw StepFailure(step: step, detail: "A DXMT DLL does not carry the Wine builtin marker.")
        }
        image.replaceSubrange((start + 0x40) ..< (start + 0x50), with: dosStub)
    }

    static func place(_ source: URL, at destination: URL) throws {
        let fm = FileManager.default
        try fm.createDirectory(at: destination.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? fm.removeItem(at: destination)
        try fm.copyItem(at: source, to: destination)
    }

    private static func untar(_ archive: URL, into directory: URL) throws {
        let result = try Shell.run("/usr/bin/tar", [
            "-xf", archive.path(percentEncoded: false), "-C", directory.path(percentEncoded: false),
        ])
        guard result.status == 0 else {
            throw StepFailure(
                step: step,
                detail: "Unpacking \(archive.lastPathComponent) failed. "
                    + result.stderr.trimmingCharacters(in: .whitespacesAndNewlines)
            )
        }
    }
}
