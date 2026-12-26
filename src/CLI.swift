import Foundation

private func renderPretty(_ payload: UsagePayload, noColor: Bool) {
    func c(_ code: String, _ s: String) -> String { noColor ? s : "\u{1B}[\(code)m\(s)\u{1B}[0m" }
    func pctCol(_ p: Double) -> String { p >= 85 ? "31" : p >= 65 ? "33" : "32" }
    func segAnsi(_ name: String) -> String {
        switch name {
        case "green1": return "92"
        case "green2": return "38;5;114"
        case "green3": return "38;5;28"
        case "green4": return "38;5;36"
        case "green5": return "32"
        default: return "32"
        }
    }
    func bar(_ p: Double, _ segs: [QuotaSegment]? = nil, _ pace: Double? = nil, width: Int = 20) -> String {
        var cells: [(String, String)] = Array(repeating: ("90", "─"), count: width)
        if let segs, !segs.isEmpty {
            var pos = 0
            for s in segs {
                let n = min(width - pos, max(s.pct > 0 ? 1 : 0, Int(((min(max(s.pct, 0), 100) / 100) * Double(width)).rounded())))
                for _ in 0..<n { cells[pos] = (segAnsi(s.color), "━"); pos += 1 }
            }
        } else {
            let cl = min(max(p, 0), 100), filled = Int(((cl / 100) * Double(width)).rounded())
            if filled == 0 && cl > 0 { cells[0] = (pctCol(cl), "╸") }
            else { for i in 0..<min(width, filled) { cells[i] = (pctCol(cl), "━") } }
        }
        if let pace, pace > 2, pace < 98 {
            let idx = min(width - 1, max(0, Int(((pace / 100) * Double(width)).rounded()) - 1))
            cells[idx] = ("97", "│")
        }
        return cells.map { c($0.0, $0.1) }.joined()
    }
    func strip(_ s: String) -> String { s.replacingOccurrences(of: "\u{1B}\\[[0-9;]*m", with: "", options: .regularExpression) }
    func padR(_ s: String, _ w: Int) -> String { s + String(repeating: " ", count: max(0, w - s.count)) }
    func padL(_ s: String, _ w: Int) -> String { String(repeating: " ", count: max(0, w - s.count)) + s }

    let allQ = payload.providers.flatMap(\.quotas)
    let labelW = max(10, allQ.map(\.label.count).max() ?? 0), detailW = max(14, allQ.map(\.detail.count).max() ?? 0)
    let dotCol = ["claude": "35", "devin": "36", "augment": "34", "codex": "32", "antigravity": "34", "grok": "37", "opencode": "35", "commandcode": "33"]

    var lines: [String] = []
    for (i, r) in payload.providers.enumerated() {
        let dot = c((r.error != nil || r.status == "depleted") ? "31" : (dotCol[r.id] ?? "37"), "●")
        let tag = r.tag.map { "  \(c("2", $0))" } ?? ""
        let badge = r.status == "depleted" ? "  \(c("31", "depleted"))" : (r.id == "augment" && r.status == "active" ? "  \(c("32", "active"))" : "")
        lines.append("\(dot) \(c("1", r.name))\(tag)\(badge)")
        if let err = r.error {
            lines.append("  \(c("31", "×")) \(c("2", err))")
        } else {
            for q in r.quotas {
                let pct = c(pctCol(q.usedPct), padL(String(format: "%.1f%%", q.usedPct), 6))
                let det = q.reset != nil ? padR(q.detail, detailW) : q.detail
                let rst = q.reset.map { "  \(c("2", $0))" } ?? ""
                lines.append("  \(c("2", padR(q.label, labelW)))  \(bar(q.usedPct, q.segments, q.pacePct))  \(pct)  \(det)\(rst)")
                if let segs = q.segments, !segs.isEmpty {
                    let leg = segs.map { "\(c(segAnsi($0.color), "●")) \(c("2", "\($0.label) \(Int($0.pct.rounded()))%"))" }.joined(separator: "  ")
                    lines.append("  \(leg)")
                }
            }
            if let s = r.summary { lines.append("  \(s)") }
            if let sub = r.subline { lines.append("  \(c("2", sub))") }
        }
        if i < payload.providers.count - 1 { lines.append("") }
    }

    let maxW = max(64, lines.map { strip($0).count }.max() ?? 64)
    let rule = c("90", String(repeating: "─", count: maxW))
    let title = "AI Usage", timing = "\(payload.elapsedMs)ms"
    print("\n  \(c("1", title))\(String(repeating: " ", count: max(2, maxW - title.count - timing.count)))\(c("2", timing))\n  \(rule)")
    for ln in lines { print(ln.isEmpty ? "" : "  \(ln)") }
    print("  \(rule)\n")
}

@main
struct AIUsageCLI {
    static func main() {
        let t0 = nowMs()
        let args = Array(CommandLine.arguments.dropFirst())
        if args.contains("-h") || args.contains("--help") {
            print("""
            ai-usage - native Swift CLI for Claude, Devin, Augment, Codex, Antigravity, Grok, OpenCode, and Command Code

            Usage: ai-usage [options]

            Options:
              --only <list>   Comma-separated providers (claude,devin,augment,codex,antigravity,grok,opencode,commandcode)
              --json          Output structured JSON
              --fresh, -f     Bypass 60s snapshot cache and fetch live
              --ttl <sec>     Cache TTL in seconds (default: 60, 0 = live)
              --no-color      Disable ANSI colors
              -h, --help      Show this help

            Environment:
              AUGMENT_MONTHLY_LIMIT_USD   Optional monthly USD cap for Augment percentage bar
              COMMANDCODE_API_KEY         Optional Command Code API key (overrides ~/.config/opencode/opencode.json)
              AI_USAGE_TTL                Default cache TTL in seconds (default: 60)
            """)
            return
        }

        let wantJson = args.contains("--json")
        let fresh = args.contains("--fresh") || args.contains("-f")
        let noColor = args.contains("--no-color") || ProcessInfo.processInfo.environment["NO_COLOR"] != nil || isatty(STDOUT_FILENO) == 0
        var only: Set<String>? = nil
        var ttl = Double(ProcessInfo.processInfo.environment["AI_USAGE_TTL"] ?? "") ?? 60
        for (i, a) in args.enumerated() {
            if a == "--only" || a.hasPrefix("--only=") {
                let raw = a.contains("=") ? String(a.split(separator: "=", maxSplits: 1).last ?? "") : (i + 1 < args.count ? args[i + 1] : "")
                let list = raw.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces).lowercased() }.filter { !$0.isEmpty }
                if !list.isEmpty { only = Set(list) }
            } else if a == "--ttl" || a.hasPrefix("--ttl=") {
                let raw = a.contains("=") ? String(a.split(separator: "=", maxSplits: 1).last ?? "") : (i + 1 < args.count ? args[i + 1] : "")
                if let v = Double(raw), v >= 0 { ttl = v }
            }
        }

        func finish(_ payload: UsagePayload) -> Never {
            if wantJson {
                let enc = JSONEncoder(); enc.outputFormatting = [.prettyPrinted, .sortedKeys]
                if let d = try? enc.encode(payload), let s = String(data: d, encoding: .utf8) { print(s) }
            } else {
                renderPretty(payload, noColor: noColor)
            }
            exit((!payload.providers.isEmpty && payload.providers.allSatisfy { $0.error != nil }) ? 1 : 0)
        }

        // Fast synchronous path: zero Task/URLSession/MetaCache startup on fresh cache hit!
        if !fresh, let cached = fastCachedPayload(only: only, ttl: ttl, t0: t0) { finish(cached) }

        let sem = DispatchSemaphore(value: 0)
        var out: UsagePayload?
        Task.detached { out = await fetchAll(only: only, fresh: fresh, ttl: ttl); sem.signal() }
        sem.wait()
        finish(out!)
    }
}
