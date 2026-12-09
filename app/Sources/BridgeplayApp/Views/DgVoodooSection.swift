import SwiftUI
import BridgeplayUI

// Settings › dgVoodoo2. Bridgeplay may not include dgVoodoo2, so the user downloads the
// official zip and the app installs it from Downloads on its own (DgVoodoo).
struct DgVoodooSection: View {
    @State private var version = DgVoodoo.installedVersion
    @State private var waiting = false
    @State private var failure: String?
    @State private var justInstalled = false
    @State private var watcher: Task<Void, Never>?

    var body: some View {
        Section {
            StatusRow(
                title: "dgVoodoo2",
                value: value,
                detail: String(localized: "Runs DirectX 8 and 9, DirectDraw and Glide games on DXMT or D3DMetal. Bridgeplay does not include it: download the official zip and Bridgeplay installs it from your Downloads folder. Then pick dgVoodoo2 in the Graphics list of a game's Bridgeplay settings in Steam."),
                secondaryAction: StatusAction(label: String(localized: "Install from Downloads")) { installNow(quiet: false) },
                action: StatusAction(label: String(localized: "Download dgVoodoo2…")) { download() }
            )
        } header: {
            Text(verbatim: "dgVoodoo2")
        }
        .onAppear {
            if version == nil {
                installNow(quiet: true)
            } else {
                // Engines set up before dgVoodoo2 was installed get their copy here.
                Task.detached { DgVoodoo.layOutEverywhere() }
            }
        }
        .onDisappear { watcher?.cancel() }
    }

    private var value: String {
        if let failure { return failure }
        if waiting { return String(localized: "Waiting for the download in Downloads…") }
        if let version, justInstalled { return String(localized: "Installed: \(version). Ready for your games.") }
        if let version { return String(localized: "Installed: \(version)") }
        return String(localized: "Not installed")
    }

    private func download() {
        HelpLinks.open(DgVoodoo.releasePage)
        failure = nil
        justInstalled = false
        waiting = true
        watcher?.cancel()
        // The browser saves the zip, or Safari unpacks it, within a few minutes at most.
        watcher = Task {
            for _ in 0 ..< 450 {
                try? await Task.sleep(for: .seconds(2))
                if Task.isCancelled { return }
                if DgVoodoo.findDownload() != nil {
                    // Let the browser finish writing before the files are read.
                    try? await Task.sleep(for: .seconds(2))
                    installNow(quiet: false)
                    return
                }
            }
            waiting = false
        }
    }

    private func installNow(quiet: Bool) {
        guard let download = DgVoodoo.findDownload() else {
            if !quiet { failure = String(localized: "No dgVoodoo2 download found in Downloads.") }
            return
        }
        do {
            let release = try DgVoodoo.install(from: download)
            version = release.version
            failure = nil
            justInstalled = !quiet
        } catch {
            if !quiet { failure = error.localizedDescription }
            justInstalled = false
        }
        waiting = false
        watcher?.cancel()
    }
}
