import Foundation
import Testing
@testable import BridgeplayApp

@Suite("dgVoodoo2 from the user's own download")
struct DgVoodooTests {

    @Test("The conf gets Direct3D 11 output and no watermarks, and nothing else changes")
    func configuresConf() {
        let conf = """
            [General]
            ;       OutputAPI: "d3d11warp", "d3d11_fl10_0"
            OutputAPI                            = bestavailable
            Adapters                             = all\r
            [Glide]
            3DfxWatermark                       = true
            [DirectX]
            dgVoodooWatermark                   = true\r
            VideoCard                           = internal3D
            """
        let out = DgVoodoo.configured(conf).components(separatedBy: "\n")
        #expect(out[1] == ";       OutputAPI: \"d3d11warp\", \"d3d11_fl10_0\"")
        #expect(out[2] == "OutputAPI                            = d3d11_fl11_0")
        #expect(out[3] == "Adapters                             = all\r")
        #expect(out[5] == "3DfxWatermark                       = false")
        #expect(out[7] == "dgVoodooWatermark                   = false\r")
        #expect(out[8] == "VideoCard                           = internal3D")
    }

    @Test("DLLs are laid out lower-case by arch, the way compat_run.sh reads backend folders")
    func installedNames() {
        #expect(DgVoodoo.installedName(of: "MS/x86/D3D9.dll") == "i386-windows/d3d9.dll")
        #expect(DgVoodoo.installedName(of: "MS/x64/D3D9.dll") == "x86_64-windows/d3d9.dll")
        #expect(DgVoodoo.installedName(of: "3Dfx/x86/Glide2x.dll") == "i386-windows/glide2x.dll")
        for release in DgVoodoo.known {
            #expect(release.files.keys.contains("MS/x86/D3D9.dll"))
            #expect(release.files.values.allSatisfy { $0.count == 64 && $0.allSatisfy(\.isHexDigit) })
        }
    }

    @Test("Downloads: the unpacked folder wins over the zip, and other files are ignored")
    func findsDownload() throws {
        let fm = FileManager.default
        let dir = fm.temporaryDirectory.appending(path: "dgv-\(UUID().uuidString)")
        defer { try? fm.removeItem(at: dir) }
        try fm.createDirectory(at: dir, withIntermediateDirectories: true)
        let stem = try #require(DgVoodoo.known.first).stem
        #expect(DgVoodoo.findDownload(in: dir) == nil)
        try Data().write(to: dir.appending(path: "dgVoodoo2_other.zip"))
        #expect(DgVoodoo.findDownload(in: dir) == nil)
        try Data().write(to: dir.appending(path: "\(stem).zip"))
        #expect(DgVoodoo.findDownload(in: dir)?.lastPathComponent == "\(stem).zip")
        let folder = dir.appending(path: "\(stem)/MS/x86")
        try fm.createDirectory(at: folder, withIntermediateDirectories: true)
        try Data().write(to: folder.appending(path: "D3D9.dll"))
        #expect(DgVoodoo.findDownload(in: dir)?.lastPathComponent == stem)
    }

    @Test("A zip that is not a known release is refused")
    func refusesUnknown() throws {
        let fm = FileManager.default
        let dir = fm.temporaryDirectory.appending(path: "dgv-\(UUID().uuidString)")
        defer { try? fm.removeItem(at: dir) }
        try fm.createDirectory(at: dir.appending(path: "MS/x86"), withIntermediateDirectories: true)
        try Data("not dgVoodoo".utf8).write(to: dir.appending(path: "MS/x86/D3D9.dll"))
        #expect(throws: DgVoodoo.Failure.self) {
            try DgVoodoo.install(
                from: dir, engines: dir.appending(path: "engines"), runners: dir.appending(path: "runners"))
        }
    }

    // Opt-in: NOTPROTON_DGVOODOO_ZIP=/path/to/dgVoodoo2_87_6.zip. Writes the real store in
    // Application Support (as the app would), and only a scratch engine.
    @Test("The official zip installs and lands in an engine's backends folder")
    func installsRealZip() throws {
        guard let path = ProcessInfo.processInfo.environment["NOTPROTON_DGVOODOO_ZIP"] else { return }
        let fm = FileManager.default
        let engines = fm.temporaryDirectory.appending(path: "dgv-engines-\(UUID().uuidString)")
        defer { try? fm.removeItem(at: engines) }
        let root = SupportPaths.crossOverRoot(inBundle: engines.appending(path: "Test.app"))
        let backends = root.appending(path: FreeEngine.backendsDirectory)
        try fm.createDirectory(at: backends, withIntermediateDirectories: true)
        // A runner clone, where games run from, gets it too.
        let runners = engines.appending(path: "runners")
        let cloneBackends = runners.appending(path: "crossover-test/CrossOver/\(FreeEngine.backendsDirectory)")
        try fm.createDirectory(at: cloneBackends, withIntermediateDirectories: true)
        let release = try DgVoodoo.install(from: URL(filePath: path), engines: engines, runners: runners)
        for (source, hash) in release.files {
            for folder in [backends, cloneBackends] {
                let laid = folder.appending(path: "dgvoodoo/\(DgVoodoo.installedName(of: source))")
                #expect(Digest.sha256IfPresent(laid) == hash, "\(source)")
            }
        }
        let conf = try String(contentsOf: backends.appending(path: "dgvoodoo/dgVoodoo.conf"), encoding: .utf8)
        #expect(conf.contains("= d3d11_fl11_0"))
        #expect(!conf.contains("dgVoodooWatermark                   = true"))
        #expect(DgVoodoo.installedVersion == release.version)
    }
}
