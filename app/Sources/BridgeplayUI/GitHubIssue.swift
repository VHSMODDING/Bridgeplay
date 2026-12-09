import Foundation

/// A bug report on Bridgeplay for Sequoia's GitHub, prefilled from the issue form. The user
/// reviews it and posts it with their own account.
public enum GitHubIssue {
    /// Bridgeplay for Sequoia, the macOS 15 fork of Bridgeplay.
    public static let repository = URL(string: "https://github.com/VHSMODDING/Bridgeplay-for-Sequoia")!

    public static func bugReport(title: String, what: String, version: String, mac: String, logs: String) -> URL? {
        let fields = [
            ("template", "bug-report.yml"),
            ("title", title),
            ("what", what),
            ("version", version),
            ("macos", mac),
            ("logs", logs),
        ]
        return issueURL(fields)
    }

    /// A game report on the fork's GitHub, prefilled from the game-report form. Values that
    /// are not one of a dropdown's options are left for the player to pick.
    public static func gameReport(name: String, appID: String, status: String, engine: String?, backend: String?,
                                  version: String, chip: String, memory: String, macOS: String, model: String?,
                                  notes: String, logs: String) -> URL? {
        let statuses = [
            "platinum": "platinum (perfect out of the box)",
            "gold": "gold (perfect after tweaks)",
            "silver": "silver (playable with minor issues)",
            "bronze": "bronze (runs, major issues)",
            "borked": "borked (does not run)",
        ]
        let backends = ["dxmt", "dxvk", "wined3d", "d3dmetal"]
        let fields: [(String, String?)] = [
            ("template", "game-report.yml"),
            ("title", "[Game] \(name) (\(appID))"),
            ("name", name),
            ("appid", appID),
            ("api", "Unknown"),
            ("status", statuses[status]),
            ("backend", backend.flatMap { backends.contains($0) ? $0 : nil }),
            ("engine", engine),
            ("fork_commit", version),
            ("chip", chip),
            ("memory", memory),
            ("macos", macOS),
            ("model", model),
            ("notes", notes),
            ("logs", logs.isEmpty ? nil : "```\n\(logs)\n```"),
        ]
        return issueURL(fields.compactMap { name, value in value.map { (name, $0) } })
    }

    private static func issueURL(_ fields: [(String, String)]) -> URL? {
        var allowed = CharacterSet.urlQueryAllowed
        allowed.remove(charactersIn: "&+=?#")
        let query = fields.compactMap { name, value in
            value.addingPercentEncoding(withAllowedCharacters: allowed).map { "\(name)=\($0)" }
        }.joined(separator: "&")
        return URL(string: "\(repository.absoluteString)/issues/new?\(query)")
    }

    /// The first line of a failure, short enough for an issue title.
    public static func summary(_ failure: String) -> String {
        String((failure.split(separator: "\n").first.map(String.init) ?? failure).prefix(80))
    }

    /// The last lines of a log, capped so the link stays under GitHub's URL limit.
    public static func tail(of url: URL, lines: Int = 40, maxCharacters: Int = 4000) -> String {
        guard let text = try? String(contentsOf: url, encoding: .utf8) else { return "" }
        let tail = text.split(separator: "\n", omittingEmptySubsequences: false).suffix(lines).joined(separator: "\n")
        return tail.count > maxCharacters ? String(tail.suffix(maxCharacters)) : tail
    }
}
