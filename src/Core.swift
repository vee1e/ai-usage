import Foundation
import SQLite3

typealias JObj = [String: Any]

struct QuotaSegment: Codable, Identifiable {
    let label: String
    let pct: Double
    let color: String
    var id: String { "\(label)-\(color)" }
}

struct QuotaRow: Codable, Identifiable {
    let label: String
    let usedPct: Double
    let detail: String
    let reset: String?
    var resetTs: Double? = nil
    var segments: [QuotaSegment]? = nil
    var pacePct: Double? = nil
    var id: String { "\(label)-\(detail)" }
}

struct ProviderResult: Codable, Identifiable {
    let id: String
    let name: String
    var tag: String? = nil
    var status: String? = nil
    var quotas: [QuotaRow] = []
    var summary: String? = nil
    var subline: String? = nil
    var source: String? = nil
    var ms: Int = 0
    var error: String? = nil
}

struct UsagePayload: Codable {
    let elapsedMs: Int
    let providers: [ProviderResult]
}

// MARK: - Split Fast Snapshot & Metadata Cache

struct SnapshotCache: Codable { let ts: Double; let augLimit: Double?; let providers: [ProviderResult] }
struct AugEntry: Codable { let tx: String?; let ts: Double; let cost: Double; let tok: Double; let model: String }
struct AugFileCache: Codable { let sig: String; let entries: [AugEntry] }
struct CookieRow: Codable { let host: String; let name: String; let value: String }
struct FFCache: Codable { let sig: String; let rows: [CookieRow] }
struct TokenCache: Codable { let hash: String; let token: String; let exp: Double; let plan: String? }
struct TagCache: Codable { let hash: String; let tag: String; let ts: Double }
struct OpenCodeAgg: Codable {
    let sig: String; let dayKey: String; let turns: Int
    let monthUsd: Double; let todayUsd: Double; let monthTokens: Double; let topModels: [String]
}

struct MetaCache: Codable {
    var ff: FFCache?
    var codex: TokenCache?
    var claudeOrgs: [String: String] = [:]
    var claudeKcSkip: Double?
    var grokTag: TagCache?
    var augFiles: [String: AugFileCache] = [:]
    var opencode: OpenCodeAgg?
    var neg: [String: Double] = [:]
}

let HOME = FileManager.default.homeDirectoryForCurrentUser.path
let FIREFOX_UA = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10.15; rv:146.0) Gecko/20100101 Firefox/146.0"
let ALL_IDS = ["claude", "devin", "augment", "codex", "antigravity", "grok", "opencode", "commandcode"]

let CACHE_DIR: URL = {
    let base = ProcessInfo.processInfo.environment["XDG_CACHE_HOME"].map { URL(fileURLWithPath: $0) }
        ?? URL(fileURLWithPath: HOME).appendingPathComponent(".cache")
    let d = base.appendingPathComponent("ai-usage", isDirectory: true)
    try? FileManager.default.createDirectory(at: d, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
    return d
}()

let AUGMENT_LIMIT: Double? = {
    if let s = ProcessInfo.processInfo.environment["AUGMENT_MONTHLY_LIMIT_USD"], let v = Double(s), v > 0 { return v }
    if let j = readJSONFile("\(HOME)/.config/ai-usage/config.json"), let v = num(j["augmentMonthlyLimitUsd"]), v > 0 { return v }
    return nil
}()

func atomicWrite(_ url: URL, _ data: Data) {
    let tmp = url.appendingPathExtension("tmp.\(getpid())")
    try? data.write(to: tmp, options: .atomic)
    chmod(tmp.path, 0o600)
    _ = rename(tmp.path, url.path)
}

func readSnapshot() -> SnapshotCache? {
    guard let d = try? Data(contentsOf: CACHE_DIR.appendingPathComponent("snapshot.json")) else { return nil }
    return try? JSONDecoder().decode(SnapshotCache.self, from: d)
}

func writeSnapshot(_ snap: SnapshotCache) {
    if let d = try? JSONEncoder().encode(snap) { atomicWrite(CACHE_DIR.appendingPathComponent("snapshot.json"), d) }
}

final class MetaBox: @unchecked Sendable {
    private let lock = NSLock()
    private let url = CACHE_DIR.appendingPathComponent("meta.json")
    private var data: MetaCache
    private var dirty = false

    init() {
        if let raw = try? Data(contentsOf: url), let m = try? JSONDecoder().decode(MetaCache.self, from: raw) {
            data = m
        } else { data = MetaCache() }
    }
    func read<T>(_ f: (MetaCache) -> T) -> T { lock.withLock { f(data) } }
    func write(_ f: (inout MetaCache) -> Void) { lock.withLock { f(&data); dirty = true } }
    func save() {
        let out: Data? = lock.withLock { guard dirty else { return nil }; dirty = false; return try? JSONEncoder().encode(data) }
        if let out { atomicWrite(url, out) }
    }
}

// MARK: - Helpers (JSON, HTTP, SQLite, Formatting)

let sharedSession: URLSession = {
    let c = URLSessionConfiguration.default
    c.urlCache = nil; c.httpShouldSetCookies = false; c.httpCookieAcceptPolicy = .never
    c.requestCachePolicy = .reloadIgnoringLocalCacheData
    c.timeoutIntervalForRequest = 6; c.timeoutIntervalForResource = 8
    return URLSession(configuration: c)
}()

func nowMs() -> Double { Date().timeIntervalSince1970 * 1000 }
func elapsed(_ t0: Double) -> Int { max(0, Int((nowMs() - t0).rounded())) }
func obj(_ a: Any?, _ k: String) -> JObj? { (a as? JObj)?[k] as? JObj }
func str(_ a: Any?, _ k: String) -> String? { (a as? JObj)?[k] as? String }
func num(_ v: Any?) -> Double? {
    if let d = v as? Double { return d.isFinite ? d : nil }
    if let i = v as? Int { return Double(i) }
    if let n = v as? NSNumber { return n.doubleValue.isFinite ? n.doubleValue : nil }
    if let s = v as? String, let d = Double(s), d.isFinite { return d }
    return nil
}
func fnv(_ s: String) -> String {
    var h: UInt64 = 14695981039346656037
    for b in s.utf8 { h ^= UInt64(b); h &*= 1099511628211 }
    return String(h, radix: 16)
}
func fmtUsd(_ n: Double) -> String { String(format: "$%.2f", n) }
func fmtTokens(_ n: Double) -> String {
    n >= 1e9 ? String(format: "%.1fB", n / 1e9) :
    n >= 1e6 ? String(format: "%.1fM", n / 1e6) :
    n >= 1e3 ? String(format: "%.1fK", n / 1e3) : "\(Int(n.rounded()))"
}
func readJSONFile(_ path: String) -> JObj? {
    guard let d = try? Data(contentsOf: URL(fileURLWithPath: path)) else { return nil }
    return try? JSONSerialization.jsonObject(with: d) as? JObj
}
func parseISO(_ s: String) -> Date? {
    let f = ISO8601DateFormatter()
    f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
    if let d = f.date(from: s) { return d }
    f.formatOptions = [.withInternetDateTime]
    return f.date(from: s)
}
func parseTS(_ v: Any?) -> Double? {
    if let n = num(v) { return n > 1e12 ? n / 1000 : n }
    if let s = v as? String, let d = parseISO(s) { return d.timeIntervalSince1970 }
    return nil
}
func paceFromRange(_ start: Any?, _ end: Any?) -> Double? {
    guard let s = parseTS(start), let e = parseTS(end), e > s else { return nil }
    return min(max((Date().timeIntervalSince1970 - s) / (e - s) * 100, 0), 100)
}
func paceFromReset(_ reset: Any?, windowSecs: Double) -> Double? {
    guard windowSecs > 0, let e = parseTS(reset) else { return nil }
    return paceFromRange(e - windowSecs, e)
}
func paceFromMonthlyReset(_ reset: Any?) -> Double? {
    guard let e = parseTS(reset) else { return nil }
    var cal = Calendar(identifier: .gregorian); cal.timeZone = TimeZone(secondsFromGMT: 0)!
    guard let s = cal.date(byAdding: .month, value: -1, to: Date(timeIntervalSince1970: e)) else { return nil }
    return paceFromRange(s.timeIntervalSince1970, e)
}
func utcMonthBounds() -> (Date, Date) {
    var cal = Calendar(identifier: .gregorian); cal.timeZone = TimeZone(secondsFromGMT: 0)!
    let s = cal.date(from: cal.dateComponents([.year, .month], from: Date()))!
    return (s, cal.date(byAdding: .month, value: 1, to: s)!)
}
func monthPacePct() -> Double {
    let (s, e) = utcMonthBounds()
    return min(max((Date().timeIntervalSince1970 - s.timeIntervalSince1970) / (e.timeIntervalSince1970 - s.timeIntervalSince1970) * 100, 0), 100)
}
func fmtReset(_ v: Any?) -> String? {
    guard let ts = parseTS(v) else { return nil }
    let diff = ts - Date().timeIntervalSince1970
    if diff <= 0 { return "resets soon" }
    let m = Int(diff / 60), h = m / 60, d = h / 24
    if d >= 2 {
        let df = DateFormatter(); df.locale = Locale(identifier: "en_US_POSIX"); df.dateFormat = "MMM d"
        return "resets \(df.string(from: Date(timeIntervalSince1970: ts))) (\(d)d)"
    }
    return h >= 1 ? (m % 60 > 0 ? "resets in \(h)h \(m % 60)m" : "resets in \(h)h") : "resets in \(max(1, m))m"
}
func nextMonthReset() -> String {
    let (_, e) = utcMonthBounds()
    return fmtReset(e.timeIntervalSince1970) ?? "resets next month"
}
func fileSig(_ path: String, wal: Bool = false) -> String? {
    let fm = FileManager.default
    guard let a = try? fm.attributesOfItem(atPath: path), let mt = a[.modificationDate] as? Date, let sz = a[.size] as? NSNumber else { return nil }
    var sig = "\(path):\(Int(mt.timeIntervalSince1970 * 1000)):\(sz)"
    if wal, let wa = try? fm.attributesOfItem(atPath: path + "-wal"), let wmt = wa[.modificationDate] as? Date, let wsz = wa[.size] as? NSNumber {
        sig += "|\(Int(wmt.timeIntervalSince1970 * 1000)):\(wsz)"
    }
    return sig
}
func httpJSON(_ urlStr: String, method: String = "GET", headers: [String: String] = [:], body: String? = nil, timeout: Double = 6) async -> (Int, Any?) {
    guard let url = URL(string: urlStr) else { return (0, nil) }
    var req = URLRequest(url: url, timeoutInterval: timeout)
    req.httpMethod = method
    headers.forEach { req.setValue($0.value, forHTTPHeaderField: $0.key) }
    if let body { req.httpBody = Data(body.utf8) }
    do {
        let (d, r) = try await sharedSession.data(for: req)
        let code = (r as? HTTPURLResponse)?.statusCode ?? 0
        return (code, (200..<300).contains(code) ? (try? JSONSerialization.jsonObject(with: d)) : nil)
    } catch { return (0, nil) }
}
func runCmd(_ path: String, _ args: [String]) -> String? {
    let p = Process(); p.executableURL = URL(fileURLWithPath: path); p.arguments = args
    let out = Pipe(); p.standardOutput = out; p.standardError = FileHandle.nullDevice
    guard (try? p.run()) != nil else { return nil }
    let d = out.fileHandleForReading.readDataToEndOfFile(); p.waitUntilExit()
    return p.terminationStatus == 0 ? String(data: d, encoding: .utf8) : nil
}
func sqliteQuery(_ path: String, _ sql: String, copyIfLocked: Bool = false, bind: ((OpaquePointer) -> Void)? = nil, row: (OpaquePointer) -> Void) -> Bool {
    func exec(_ p: String) -> Bool {
        var db: OpaquePointer?
        guard sqlite3_open_v2(p, &db, SQLITE_OPEN_READONLY, nil) == SQLITE_OK, let db else { if let db { sqlite3_close(db) }; return false }
        defer { sqlite3_close(db) }
        sqlite3_busy_timeout(db, 150)
        var s: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &s, nil) == SQLITE_OK, let s else { return false }
        defer { sqlite3_finalize(s) }
        bind?(s)
        while true {
            let rc = sqlite3_step(s)
            if rc == SQLITE_ROW { row(s) } else { return rc == SQLITE_DONE }
        }
    }
    if exec(path) { return true }
    guard copyIfLocked else { return false }
    let fm = FileManager.default, dir = fm.temporaryDirectory.appendingPathComponent("aiu-\(UUID().uuidString)")
    guard (try? fm.createDirectory(at: dir, withIntermediateDirectories: true)) != nil else { return false }
    defer { try? fm.removeItem(at: dir) }
    let dst = dir.appendingPathComponent("db.sqlite").path
    guard (try? fm.copyItem(atPath: path, toPath: dst)) != nil else { return false }
    for ext in ["-wal", "-shm"] where fm.fileExists(atPath: path + ext) { try? fm.copyItem(atPath: path + ext, toPath: dst + ext) }
    return exec(dst)
}
func colStr(_ s: OpaquePointer, _ i: Int32) -> String { sqlite3_column_text(s, i).map { String(cString: $0) } ?? "" }
func cookieHdr(_ m: [String: String]) -> String { m.keys.sorted().map { "\($0)=\(m[$0]!)" }.joined(separator: "; ") }
func errRes(_ id: String, _ name: String, _ t0: Double, _ msg: String, tag: String? = nil) -> ProviderResult {
    ProviderResult(id: id, name: name, tag: tag, ms: elapsed(t0), error: msg)
}
func pctRow(_ lbl: String, _ pct: Double, _ reset: Any? = nil, dec: Int = 0, segments: [QuotaSegment]? = nil, pace: Double? = nil) -> QuotaRow {
    QuotaRow(label: lbl, usedPct: pct, detail: String(format: "%.\(dec)f%% used", pct), reset: fmtReset(reset), resetTs: parseTS(reset), segments: segments, pacePct: pace)
}

// MARK: - Firefox Cookie Loader (Single Cached Read Per Run)

actor FirefoxCookies {
    private var rows: [CookieRow]?
    func get(_ hosts: Set<String>, meta: MetaBox) -> [String: String] {
        let all = rows ?? load(meta); rows = all
        var m: [String: String] = [:]
        for r in all where hosts.contains(r.host) { m[r.name] = r.value }
        return m
    }
    private func load(_ meta: MetaBox) -> [CookieRow] {
        let dir = "\(HOME)/Library/Application Support/Firefox/Profiles"
        guard let list = try? FileManager.default.contentsOfDirectory(atPath: dir) else { return [] }
        let cands = list.compactMap { n -> (String, Date)? in
            let p = "\(dir)/\(n)/cookies.sqlite"
            return ((try? FileManager.default.attributesOfItem(atPath: p))?[.modificationDate] as? Date).map { (p, $0) }
        }.sorted { $0.1 > $1.1 }
        let sql = "SELECT host,name,value FROM moz_cookies WHERE host IN ('claude.ai','.claude.ai','app.augmentcode.com','.augmentcode.com','chatgpt.com','.chatgpt.com','grok.com','.grok.com')"
        for (p, _) in cands {
            if let sig = fileSig(p, wal: true), let hit = meta.read({ $0.ff }), hit.sig == sig { return hit.rows }
            var out: [CookieRow] = []
            if sqliteQuery(p, sql, copyIfLocked: true, row: { s in out.append(CookieRow(host: colStr(s, 0), name: colStr(s, 1), value: colStr(s, 2))) }), !out.isEmpty {
                if let sig = fileSig(p, wal: true) { meta.write { $0.ff = FFCache(sig: sig, rows: out) } }
                return out
            }
        }
        return []
    }
}

// MARK: - 1. Claude

func parseClaude(_ d: JObj, tag: String?, src: String, t0: Double) -> ProviderResult {
    var q: [QuotaRow] = []
    for (lbl, k, win) in [("5h", "five_hour", 18000.0), ("Weekly", "seven_day", 604800.0), ("Weekly Opus", "seven_day_opus", 604800.0), ("Weekly Sonnet", "seven_day_sonnet", 604800.0)] {
        if let o = obj(d, k), let pct = num(o["utilization"]) { q.append(pctRow(lbl, pct, o["resets_at"], pace: paceFromReset(o["resets_at"], windowSecs: win))) }
    }
    if let ex = obj(d, "extra_usage"), ex["is_enabled"] as? Bool == true, let lim = num(ex["monthly_limit"]) {
        let div = pow(10.0, num(ex["decimal_places"]) ?? 2), u = (num(ex["used_credits"]) ?? 0) / div, l = lim / div
        let rts = parseTS(ex["resets_at"]) ?? utcMonthBounds().1.timeIntervalSince1970
        q.append(QuotaRow(label: "Monthly", usedPct: num(ex["utilization"]) ?? (l > 0 ? u / l * 100 : 0), detail: "\(fmtUsd(u)) / \(fmtUsd(l))", reset: fmtReset(rts) ?? nextMonthReset(), resetTs: rts, pacePct: monthPacePct()))
    } else if let sp = obj(d, "spend"), sp["enabled"] as? Bool == true, let lo = obj(sp, "limit"), let lm = num(lo["amount_minor"]) {
        let div = pow(10.0, num(lo["exponent"]) ?? 2), u = (num(obj(sp, "used")?["amount_minor"]) ?? 0) / div, l = lm / div
        let rts = parseTS(sp["resets_at"]) ?? utcMonthBounds().1.timeIntervalSince1970
        q.append(QuotaRow(label: "Monthly", usedPct: num(sp["percent"]) ?? (l > 0 ? u / l * 100 : 0), detail: "\(fmtUsd(u)) / \(fmtUsd(l))", reset: fmtReset(rts) ?? nextMonthReset(), resetTs: rts, pacePct: monthPacePct()))
    }
    return ProviderResult(id: "claude", name: "Claude", tag: tag, status: "active", quotas: q,
                          summary: q.isEmpty ? "No active quota windows reported" : nil, source: src, ms: elapsed(t0))
}

func fetchClaude(ff: FirefoxCookies, meta: MetaBox) async -> ProviderResult {
    let t0 = nowMs()
    let skipKc = meta.read { $0.claudeKcSkip ?? 0 } > Date().timeIntervalSince1970
    async let oauthTask: (String, String?)? = {
        guard !skipKc else { return nil }
        guard let raw = runCmd("/usr/bin/security", ["find-generic-password", "-s", "Claude Code-credentials", "-w"]),
              let d = raw.trimmingCharacters(in: .whitespacesAndNewlines).data(using: .utf8),
              let j = try? JSONSerialization.jsonObject(with: d) as? JObj else {
            meta.write { $0.claudeKcSkip = Date().timeIntervalSince1970 + 300 }; return nil
        }
        let o = obj(j, "claudeAiOauth") ?? j
        guard let tok = str(o, "accessToken"), (num(o["expiresAt"]) ?? .infinity) > nowMs() + 30_000 else {
            meta.write { $0.claudeKcSkip = Date().timeIntervalSince1970 + 300 }; return nil
        }
        return (tok, str(o, "subscriptionType")?.capitalized)
    }()
    async let ckTask = ff.get(["claude.ai", ".claude.ai"], meta: meta)

    if let (tok, sub) = await oauthTask {
        let (_, res) = await httpJSON("https://api.anthropic.com/api/oauth/usage", headers: [
            "Authorization": "Bearer \(tok)", "anthropic-beta": "oauth-2025-04-20", "User-Agent": "claude-code/2.1"
        ])
        if let d = res as? JObj { return parseClaude(d, tag: sub, src: "oauth", t0: t0) }
    }
    let ck = await ckTask
    guard ck["sessionKey"] != nil else { return errRes("claude", "Claude", t0, "No valid OAuth token or Firefox claude.ai session found") }
    let hdrs = ["Cookie": cookieHdr(ck), "Accept": "application/json", "User-Agent": FIREFOX_UA]
    var orgId = ck["lastActiveOrg"]
    var tag = orgId.flatMap { oid in meta.read { $0.claudeOrgs[oid] } }
    let needOrgs = orgId == nil || tag == nil
    async let orgsTask: [JObj]? = needOrgs ? await httpJSON("https://claude.ai/api/organizations", headers: hdrs).1 as? [JObj] : nil
    if orgId == nil {
        orgId = (await orgsTask)?.first?["uuid"] as? String
        guard orgId != nil else { return errRes("claude", "Claude", t0, "Could not resolve Claude organization ID") }
    }
    let (code, uObj) = await httpJSON("https://claude.ai/api/organizations/\(orgId!)/usage", headers: hdrs)
    if let orgs = await orgsTask, let org = orgs.first(where: { str($0, "uuid") == orgId }) ?? orgs.first {
        let tier = (str(org, "rate_limit_tier") ?? "").contains("enterprise") ? "Enterprise" : str(org, "billing_type")
        let built = [str(org, "name"), tier].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " · ")
        if !built.isEmpty { tag = built; meta.write { $0.claudeOrgs[orgId!] = built } }
    }
    guard let d = uObj as? JObj else { return errRes("claude", "Claude", t0, "HTTP \(code) from claude.ai (sign in again in Firefox)") }
    return parseClaude(d, tag: tag, src: "firefox", t0: t0)
}

// MARK: - 2. Devin

func fetchDevin() async -> ProviderResult {
    let t0 = nowMs()
    guard let text = try? String(contentsOfFile: "\(HOME)/.local/share/devin/credentials.toml", encoding: .utf8) else {
        return errRes("devin", "Devin", t0, "Missing ~/.local/share/devin/credentials.toml")
    }
    var kv: [String: String] = [:]
    for raw in text.split(separator: "\n") {
        let l = raw.trimmingCharacters(in: .whitespaces)
        if l.isEmpty || l.hasPrefix("#") || l.hasPrefix("[") { continue }
        guard let eq = l.firstIndex(of: "=") else { continue }
        let k = l[..<eq].trimmingCharacters(in: .whitespaces)
        let v = l[l.index(after: eq)...].trimmingCharacters(in: .whitespaces).trimmingCharacters(in: CharacterSet(charactersIn: "\"'"))
        kv[k] = v
    }
    guard let key = kv["windsurf_api_key"], !key.isEmpty else { return errRes("devin", "Devin", t0, "No windsurf_api_key in credentials.toml") }
    let srv = (kv["api_server_url"] ?? "https://server.codeium.com").replacingOccurrences(of: "/$", with: "", options: .regularExpression)
    let body = "{\"metadata\":{\"apiKey\":\"\(key)\",\"ideName\":\"devin\",\"ideVersion\":\"3000.17.20\",\"extensionName\":\"devin\",\"extensionVersion\":\"3000.17.20\"}}"
    let (code, res) = await httpJSON("\(srv)/exa.seat_management_pb.SeatManagementService/GetUserStatus",
                                     method: "POST", headers: ["Content-Type": "application/json", "Connect-Protocol-Version": "1"], body: body)
    guard let d = res as? JObj else { return errRes("devin", "Devin", t0, "HTTP \(code) from Devin status API") }
    let ps = obj(obj(d, "userStatus"), "planStatus") ?? [:], pi = obj(ps, "planInfo") ?? [:], di = obj(pi, "devinInfo") ?? [:]
    let tag = [str(di, "accountDisplayName"), pi["isEnterprise"] as? Bool == true ? "Enterprise" : str(pi, "planName")].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " · ")
    var q: [QuotaRow] = []
    let lim = num(ps["acuLimit"]) ?? num(ps["primaryAcuLimit"]) ?? 0, used = num(ps["acuConsumed"]) ?? 0
    if lim > 0 {
        let devinPace: Double = {
            if let e = parseTS(ps["planEnd"]), abs(e - utcMonthBounds().1.timeIntervalSince1970) < 86_400 { return monthPacePct() }
            return paceFromRange(ps["planStart"], ps["planEnd"]) ?? monthPacePct()
        }()
        q.append(QuotaRow(label: "Cycle", usedPct: used / lim * 100, detail: "\(String(format: "%.2f", used)) / \(Int(lim)) ACUs", reset: fmtReset(ps["planEnd"]), resetTs: parseTS(ps["planEnd"]), pacePct: devinPace))
    }
    for (lbl, rk, tk, win) in [("Daily", "dailyQuotaRemainingPercent", "dailyQuotaResetAtUnix", 86400.0), ("Weekly", "weeklyQuotaRemainingPercent", "weeklyQuotaResetAtUnix", 604800.0)] {
        if let rem = num(ps[rk]) { q.append(pctRow(lbl, max(0, 100 - rem), ps[tk], pace: paceFromReset(ps[tk], windowSecs: win))) }
    }
    return ProviderResult(id: "devin", name: "Devin", tag: tag.isEmpty ? nil : tag, status: "active", quotas: q,
                          summary: q.isEmpty ? "No active quota data" : nil, source: "devin-rpc", ms: elapsed(t0))
}

// MARK: - 3. Augment Code

func scanAugment(_ meta: MetaBox) -> (monthUsd: Double, todayUsd: Double, tokens: Double, turns: Int, byModel: [String: Double]) {
    let fm = FileManager.default, cal = Calendar.current, now = Date()
    let monthStart = cal.date(from: cal.dateComponents([.year, .month], from: now))!.timeIntervalSince1970 * 1000
    let todayStart = cal.startOfDay(for: now).timeIntervalSince1970 * 1000
    let cached = meta.read { $0.augFiles }
    var all: [AugEntry] = [], updated: [String: AugFileCache] = [:]

    for root in ["\(HOME)/.local/share/augment/sessions-v2", "\(HOME)/.augment/sessions-v2"] where fm.fileExists(atPath: root) {
        for d in (try? fm.contentsOfDirectory(atPath: root)) ?? [] {
            let dp = "\(root)/\(d)"
            for f in (try? fm.contentsOfDirectory(atPath: dp)) ?? [] where f.hasSuffix(".jsonl") {
                let fp = "\(dp)/\(f)"
                guard let a = try? fm.attributesOfItem(atPath: fp), let mt = a[.modificationDate] as? Date,
                      mt.timeIntervalSince1970 * 1000 >= monthStart, let sz = a[.size] as? NSNumber else { continue }
                let sig = "\(Int(mt.timeIntervalSince1970 * 1000)):\(sz)"
                if let hit = cached[fp], hit.sig == sig { all.append(contentsOf: hit.entries); continue }
                guard let raw = try? String(contentsOfFile: fp, encoding: .utf8) else { continue }
                var entries: [AugEntry] = []
                for ln in raw.split(separator: "\n") where ln.contains("\"usage\"") || ln.contains("\"billingMetadata\"") {
                    guard let data = ln.data(using: .utf8), let o = try? JSONSerialization.jsonObject(with: data) as? JObj,
                          let msg = obj(o, "message"), msg["usage"] != nil, let td = str(o, "timestamp").flatMap(parseISO) else { continue }
                    let bm = obj(msg, "billingMetadata") ?? obj(o, "billingMetadata"), u = obj(msg, "usage")
                    let cost = num(bm?["cost_usd"]) ?? num(obj(u, "cost")?["total"]) ?? 0
                    let mdl = (str(msg, "model") ?? str(bm, "effective_model_name") ?? "unknown")
                        .replacingOccurrences(of: "-1m-v\\d+.*$|-v\\d+-.*$|-agent$", with: "", options: .regularExpression)
                    entries.append(AugEntry(tx: str(bm, "transaction_id"), ts: td.timeIntervalSince1970 * 1000, cost: cost, tok: num(u?["totalTokens"]) ?? 0, model: mdl))
                }
                updated[fp] = AugFileCache(sig: sig, entries: entries); all.append(contentsOf: entries)
            }
        }
    }
    if !updated.isEmpty { meta.write { for (k, v) in updated { $0.augFiles[k] = v } } }
    var seen = Set<String>(), mUsd = 0.0, tUsd = 0.0, tok = 0.0, turns = 0, byM: [String: Double] = [:]
    for e in all where e.ts >= monthStart {
        if let tx = e.tx, !seen.insert(tx).inserted { continue }
        mUsd += e.cost; if e.ts >= todayStart { tUsd += e.cost }
        tok += e.tok; turns += 1; byM[e.model, default: 0] += e.cost
    }
    return (mUsd, tUsd, tok, turns, byM)
}

func fetchAugment(ff: FirefoxCookies, meta: MetaBox) async -> ProviderResult {
    let t0 = nowMs()
    let sess = ["\(HOME)/.local/share/augment/session.json", "\(HOME)/.augment/session.json"].compactMap(readJSONFile).first
    let tenant = str(sess, "tenantURL")?.replacingOccurrences(of: "/$", with: "", options: .regularExpression), token = str(sess, "accessToken")

    async let subTask: JObj? = {
        guard let tenant, let token else { return nil }
        return await httpJSON("\(tenant)/subscription-info", method: "POST",
                              headers: ["Authorization": "Bearer \(token)", "Content-Type": "application/json"], body: "{}").1 as? JObj
    }()
    async let webTask: JObj? = {
        if AUGMENT_LIMIT != nil { return nil }
        let ck = await ff.get(["app.augmentcode.com", ".augmentcode.com"], meta: meta)
        guard !ck.isEmpty else { return nil }
        let hdr = cookieHdr(ck), nk = "aug-web:\(fnv(hdr))"
        if let ts = meta.read({ $0.neg[nk] }), Date().timeIntervalSince1970 - ts < 3600 { return nil }
        let (code, res) = await httpJSON("https://app.augmentcode.com/api/credits", headers: ["Cookie": hdr, "Accept": "application/json", "User-Agent": FIREFOX_UA], timeout: 3)
        if [401, 403, 404].contains(code) { meta.write { $0.neg[nk] = Date().timeIntervalSince1970 } }
        return res as? JObj
    }()
    let local = scanAugment(meta)
    let (sub, web) = await (subTask, webTask)

    var q: [QuotaRow] = []
    if let w = web, let used = num(w["creditsUsed"]) ?? num(w["used"]) {
        let rem = num(w["creditsRemaining"]) ?? num(w["remaining"])
        if let tot = num(w["totalCredits"]) ?? num(w["includedCredits"]) ?? rem.map({ used + $0 }), tot > 0 {
            let nf = NumberFormatter(); nf.numberStyle = .decimal
            q.append(QuotaRow(label: "Credits", usedPct: used / tot * 100,
                              detail: "\(nf.string(from: NSNumber(value: used)) ?? "\(Int(used))") / \(nf.string(from: NSNumber(value: tot)) ?? "\(Int(tot))") credits",
                              reset: fmtReset(w["resetAt"]), resetTs: parseTS(w["resetAt"])))
        }
    }
    let active = obj(obj(sub, "subscription"), "ActiveSubscription")
    if q.isEmpty, let lim = AUGMENT_LIMIT {
        let rts = parseTS(active?["end_date"]) ?? utcMonthBounds().1.timeIntervalSince1970
        q.append(QuotaRow(label: "Monthly", usedPct: local.monthUsd / lim * 100, detail: "\(fmtUsd(local.monthUsd)) / \(fmtUsd(lim))", reset: fmtReset(rts) ?? nextMonthReset(), resetTs: rts, pacePct: monthPacePct()))
    }
    let top = local.byModel.sorted { $0.value > $1.value }.prefix(3).map { "\($0.key) \(fmtUsd($0.value))" }
    let subParts = q.isEmpty ? top : (["\(fmtUsd(local.todayUsd)) today", "\(fmtTokens(local.tokens)) tokens"] + top)
    return ProviderResult(id: "augment", name: "Augment", tag: active != nil ? (q.isEmpty ? "Metered" : "Plan") : nil,
                          status: active.map { ($0["usage_balance_depleted"] as? Bool == true) ? "depleted" : "active" },
                          quotas: q, summary: q.isEmpty && local.turns > 0 ? "\(fmtUsd(local.monthUsd)) this month  ·  \(fmtUsd(local.todayUsd)) today  ·  \(fmtTokens(local.tokens)) tokens" : nil,
                          subline: subParts.isEmpty ? nil : subParts.joined(separator: "  ·  "),
                          source: web != nil ? "web+local" : active != nil ? "api+local" : "local", ms: elapsed(t0),
                          error: active == nil && web == nil && local.turns == 0 ? "No Augment session or local logs found" : nil)
}

// MARK: - 4. Codex / ChatGPT

func jwtExp(_ tok: String) -> Double? {
    let parts = tok.split(separator: "."); guard parts.count >= 2 else { return nil }
    var b64 = parts[1].replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
    while b64.count % 4 != 0 { b64.append("=") }
    return Data(base64Encoded: b64).flatMap { try? JSONSerialization.jsonObject(with: $0) as? JObj }.flatMap { num($0["exp"]) }
}

func fetchCodex(ff: FirefoxCookies, meta: MetaBox) async -> ProviderResult {
    let t0 = nowMs()
    let ckMap = await ff.get(["chatgpt.com", ".chatgpt.com"], meta: meta)
    guard !ckMap.isEmpty else { return errRes("codex", "Codex", t0, "No Firefox chatgpt.com session found") }
    let ck = cookieHdr(ckMap), h = fnv(ck)

    func getSession() async -> (Int, String?, String?) {
        let (code, res) = await httpJSON("https://chatgpt.com/api/auth/session", headers: ["Cookie": ck, "Accept": "application/json", "User-Agent": FIREFOX_UA])
        let tok = str(res, "accessToken"), plan = str(obj(res, "account"), "planType")
        if let tok { meta.write { $0.codex = TokenCache(hash: h, token: tok, exp: jwtExp(tok) ?? (Date().timeIntervalSince1970 + 1800), plan: plan) } }
        return (code, tok, plan)
    }
    var tok: String?, planFb: String?, cached = false
    if let c = meta.read({ $0.codex }), c.hash == h, c.exp > Date().timeIntervalSince1970 + 60 { tok = c.token; planFb = c.plan; cached = true }
    else {
        let (c, t, p) = await getSession()
        guard let t else { return errRes("codex", "Codex", t0, c == 200 ? "Signed out of chatgpt.com in Firefox" : "HTTP \(c) from chatgpt.com") }
        tok = t; planFb = p
    }
    func getUsage(_ t: String) async -> (Int, Any?) {
        await httpJSON("https://chatgpt.com/backend-api/wham/usage", headers: ["Authorization": "Bearer \(t)", "Cookie": ck, "Accept": "application/json", "User-Agent": FIREFOX_UA])
    }
    var (code, uObj) = await getUsage(tok!)
    if cached && (code == 401 || code == 403) {
        let (sc, t, p) = await getSession()
        guard let t else { return errRes("codex", "Codex", t0, sc == 200 ? "Signed out of chatgpt.com in Firefox" : "HTTP \(sc) from chatgpt.com") }
        planFb = p; (code, uObj) = await getUsage(t)
    }
    guard let u = uObj as? JObj else { return errRes("codex", "Codex", t0, "HTTP \(code) from ChatGPT usage API") }
    let plan = str(u, "plan_type") ?? planFb ?? ""
    var q: [QuotaRow] = [], rl = obj(u, "rate_limit")
    if let pw = obj(rl, "primary_window") {
        let secs = num(pw["limit_window_seconds"]) ?? 18000, hrs = Int((secs / 3600).rounded())
        q.append(pctRow("\(hrs)h", num(pw["used_percent"]) ?? 0, pw["reset_at"], pace: paceFromReset(pw["reset_at"], windowSecs: secs)))
    }
    if let sw = obj(rl, "secondary_window") {
        let secs = num(sw["limit_window_seconds"]) ?? 604800, days = Int((secs / 86400).rounded())
        q.append(pctRow(days == 7 ? "Weekly" : "\(days)d", num(sw["used_percent"]) ?? 0, sw["reset_at"], pace: paceFromReset(sw["reset_at"], windowSecs: secs)))
    }
    return ProviderResult(id: "codex", name: "Codex", tag: ["ChatGPT", plan.isEmpty ? nil : plan.capitalized].compactMap { $0 }.joined(separator: " · "),
                          status: rl?["limit_reached"] as? Bool == true ? "depleted" : "active",
                          quotas: q, summary: q.isEmpty ? "No active quota windows" : nil, source: "firefox", ms: elapsed(t0))
}

// MARK: - 5. Antigravity

func shortAg(_ id: String, _ fb: String) -> String {
    ["gemini-5h": "5h", "gemini-weekly": "Weekly"][id] ?? fb
}

func isThirdPartyAg(_ id: String, _ label: String) -> Bool {
    id.hasPrefix("3p-") || label.localizedCaseInsensitiveContains("claude") || label.localizedCaseInsensitiveContains("gpt") || label.hasPrefix("3P")
}

func fetchAntigravity() async -> ProviderResult {
    let t0 = nowMs()
    if let j = readJSONFile("\(HOME)/.local/t3/caches/antigravity.json"),
       let ul = obj(j, "usageLimits"), let wins = ul["windows"] as? [JObj], !wins.isEmpty,
       let checked = (str(ul, "checkedAt") ?? str(j, "checkedAt")).flatMap(parseISO), Date().timeIntervalSince(checked) < 1200 {
        let q = wins.compactMap { w -> QuotaRow? in
            let id = str(w, "id") ?? "", lbl = str(w, "label") ?? "Quota"
            guard !isThirdPartyAg(id, lbl) else { return nil }
            let winSecs = (num(w["windowDurationMins"]) ?? (id.contains("weekly") ? 10080 : 300)) * 60
            return pctRow(shortAg(id, lbl), num(w["usedPercent"]) ?? 0, w["resetsAt"], dec: 1, pace: paceFromReset(w["resetsAt"], windowSecs: winSecs))
        }
        return ProviderResult(id: "antigravity", name: "Antigravity", tag: str(obj(j, "auth"), "label") ?? "Google", status: "active", quotas: q, source: "t3-cache", ms: elapsed(t0))
    }
    let agy = FileManager.default.fileExists(atPath: "\(HOME)/.local/bin/agy") ? "\(HOME)/.local/bin/agy" : "/usr/bin/env"
    guard let out = runCmd(agy, agy == "/usr/bin/env" ? ["agy", "usage", "--json"] : ["usage", "--json"]),
          let d = out.data(using: .utf8), let j = try? JSONSerialization.jsonObject(with: d) as? JObj else {
        return errRes("antigravity", "Antigravity", t0, "Could not read Antigravity usage")
    }
    var q: [QuotaRow] = []
    for g in (obj(obj(j, "command"), "data")?["groups"] as? [JObj] ?? []) {
        for b in (g["buckets"] as? [JObj] ?? []) {
            let id = str(b, "id") ?? "", name = str(b, "name") ?? "Quota"
            guard !isThirdPartyAg(id, name) else { continue }
            let winSecs = id.contains("weekly") ? 604800.0 : 18000.0
            q.append(pctRow(shortAg(id, name), max(0, min(100, (1 - (num(b["remaining_fraction"]) ?? 1)) * 100)), b["reset_time"], dec: 1, pace: paceFromReset(b["reset_time"], windowSecs: winSecs)))
        }
    }
    return ProviderResult(id: "antigravity", name: "Antigravity", tag: "Google", status: "active", quotas: q, source: "agy-cli", ms: elapsed(t0))
}

// MARK: - 6. Grok

func grokProductName(_ raw: String) -> String {
    let map = [
        "PRODUCT_GROK_CHAT": "Chat", "PRODUCT_GROK_BOT": "Grok Bot", "PRODUCT_GROK_BUILD": "Build",
        "PRODUCT_GROK_IMAGINE": "Imagine", "PRODUCT_GROK_VOICE": "Voice", "PRODUCT_GROK_PLUGINS": "Plugins",
        "PRODUCT_GROK_APP_BUILDER": "App Builder", "PRODUCT_GROK_TASKS": "Tasks",
        "PRODUCT_CURSOR": "Cursor", "PRODUCT_BUGBOT": "Bugbot", "PRODUCT_API": "API"
    ]
    if let hit = map[raw] { return hit }
    return raw.replacingOccurrences(of: "^PRODUCT_(GROK_)?", with: "", options: .regularExpression)
        .split(separator: "_").map { $0.capitalized }.joined(separator: " ")
}

func grokProductColor(_ raw: String) -> String {
    switch raw {
    case "PRODUCT_GROK_CHAT": return "green1"
    case "PRODUCT_GROK_BUILD": return "green2"
    case "PRODUCT_GROK_BOT": return "green3"
    case "PRODUCT_GROK_IMAGINE": return "green4"
    case "PRODUCT_GROK_VOICE": return "green5"
    default: return "green2"
    }
}

func grokTagFromProfile(_ profObj: JObj?) -> String? {
    guard let held = obj(profObj, "profile")?["heldPlanSurfaces"] as? [JObj], !held.isEmpty else { return nil }
    let best = held.max { a, b in
        let ra = num(obj(obj(a, "limits"), "plan.rank")?["count"]) ?? -1
        let rb = num(obj(obj(b, "limits"), "plan.rank")?["count"]) ?? -1
        return ra < rb
    }
    if let disp = str(obj(best, "surfaceNames"), "SURFACE_DISPLAY"), !disp.isEmpty { return disp }
    return nil
}

func fetchGrok(ff: FirefoxCookies, meta: MetaBox) async -> ProviderResult {
    let t0 = nowMs()
    let ckMap = await ff.get(["grok.com", ".grok.com"], meta: meta)
    var q: [QuotaRow] = [], tag: String? = nil, subline: String? = nil, status = "active", src = "firefox"
    if !ckMap.isEmpty {
        let ck = cookieHdr(ckMap), h = fnv("v3:" + ck)
        let hdrs = ["Cookie": ck, "Accept": "application/json", "Content-Type": "application/json", "User-Agent": FIREFOX_UA]
        if let c = meta.read({ $0.grokTag }), c.hash == h, Date().timeIntervalSince1970 - c.ts < 86_400 { tag = c.tag }
        let needSub = tag == nil
        async let creditsTask = httpJSON("https://grok.com/rest/grok/credits", headers: hdrs)
        async let profTask: JObj? = needSub ? await httpJSON("https://grok.com/rest/plan/profile", headers: hdrs).1 as? JObj : nil
        let ((_, creditsObj), profObj) = await (creditsTask, profTask)

        if let res = grokTagFromProfile(profObj) {
            tag = res
            meta.write { $0.grokTag = TagCache(hash: h, tag: res, ts: Date().timeIntervalSince1970) }
        }

        if let cfg = obj(creditsObj, "config"), cfg["isUnifiedBillingUser"] as? Bool != false,
           let pct = num(cfg["creditUsagePercent"]) {
            let period = obj(cfg, "currentPeriod")
            let pType = str(period, "type") ?? ""
            let lbl = pType.contains("WEEKLY") ? "Weekly" : pType.contains("MONTHLY") ? "Monthly" : "Usage"
            let resetAt = period?["end"] ?? cfg["billingPeriodEnd"]

            let segs = (cfg["productUsage"] as? [JObj] ?? []).compactMap { p -> QuotaSegment? in
                guard let name = str(p, "product"), let u = num(p["usagePercent"]), u > 0 else { return nil }
                return QuotaSegment(label: grokProductName(name), pct: u, color: grokProductColor(name))
            }.sorted { $0.pct > $1.pct }

            let pace = paceFromRange(period?["start"] ?? cfg["billingPeriodStart"], resetAt)
            q.append(pctRow(lbl, pct, resetAt, segments: segs.isEmpty ? nil : segs, pace: pace))
            if pct >= 100 { status = "depleted" }

            if let cap = num(obj(cfg, "onDemandCap")?["val"]), cap > 0 {
                let used = num(obj(cfg, "onDemandUsed")?["val"]) ?? 0
                q.append(QuotaRow(label: "On-demand", usedPct: used / cap * 100, detail: "\(fmtUsd(used / 100)) / \(fmtUsd(cap / 100))", reset: fmtReset(cfg["billingPeriodEnd"]), resetTs: parseTS(cfg["billingPeriodEnd"])))
                if used < cap { status = "active" }
            } else if let add = obj(cfg, "additionalUsageLimit"), str(add, "state") == "STATE_LIMITED",
                      let lim = num(obj(add, "limit")?["val"]), lim > 0 {
                let spent = num(obj(add, "spent")?["val"]) ?? 0
                q.append(QuotaRow(label: "Extra usage", usedPct: spent / lim * 100, detail: "\(fmtUsd(spent / 100)) / \(fmtUsd(lim / 100))", reset: fmtReset(add["resetsAt"]), resetTs: parseTS(add["resetsAt"])))
                if add["reached"] as? Bool != true { status = "active" }
            }

            if let bal = num(obj(cfg, "prepaidBalance")?["val"]), bal > 0 {
                subline = "\(fmtUsd(bal / 100)) credits"
                status = "active"
            }
        } else {
            let (_, rlObj) = await httpJSON("https://grok.com/rest/rate-limits", method: "POST", headers: hdrs, body: "{\"requestKind\":\"DEFAULT\",\"modelName\":\"grok-4\"}")
            if let rl = rlObj as? JObj, let tot = num(rl["totalQueries"]), tot > 0 {
                let used = max(0, tot - (num(rl["remainingQueries"]) ?? tot)), hrs = Int(((num(rl["windowSizeSeconds"]) ?? 7200) / 3600).rounded())
                q.append(QuotaRow(label: "\(hrs)h", usedPct: used / tot * 100, detail: "\(Int(used)) / \(Int(tot)) queries", reset: "rolling \(hrs)h"))
                if used >= tot { status = "depleted" }
            }
        }
    }
    if q.isEmpty, let j = readJSONFile("\(HOME)/.local/t3/caches/grok.json"), let wins = obj(j, "usageLimits")?["windows"] as? [JObj] {
        for w in wins {
            guard let r = str(w, "resetsAt"), let d = parseISO(r), d > Date() else { continue }
            q.append(pctRow(str(w, "label") ?? "Weekly", num(w["usedPercent"]) ?? 0, r))
            src = "t3-cache"
        }
    }
    guard !q.isEmpty else { return errRes("grok", "Grok", t0, "No active Grok usage data found", tag: tag) }
    return ProviderResult(id: "grok", name: "Grok", tag: tag, status: status, quotas: q, subline: subline, source: src, ms: elapsed(t0))
}

// MARK: - 7. OpenCode

func fetchOpenCode() async -> ProviderResult {
    let t0 = nowMs()
    guard let key = str(obj(readJSONFile("\(HOME)/.local/share/opencode/auth.json"), "opencode-go"), "key"), !key.isEmpty else {
        return ProviderResult(id: "opencode", name: "OpenCode", tag: "Go", status: "ended", quotas: [], summary: "No active subscription", source: "opencode-go", ms: elapsed(t0))
    }
    let (code, res) = await httpJSON("https://opencode.ai/zen/go/v1/usage", headers: ["Authorization": "Bearer \(key)", "Accept": "application/json", "User-Agent": "ai-usage/2.0"], timeout: 5)
    if code == 403 {
        return ProviderResult(id: "opencode", name: "OpenCode", tag: "Go", status: "ended", quotas: [], summary: "Subscription ended", source: "opencode-go", ms: elapsed(t0))
    }
    guard let go = res as? JObj else {
        return errRes("opencode", "OpenCode", t0, code == 0 ? "Could not reach OpenCode API" : "HTTP \(code) from OpenCode API", tag: "Go")
    }
    let usage = obj(go, "usage") ?? go
    var q: [QuotaRow] = []
    var depleted = false
    for (lbl, keys, win) in [("5h", ["rolling", "fiveHour"], 18000.0 as Double?), ("Weekly", ["weekly"], 604800.0), ("Monthly", ["monthly"], nil)] {
        guard let w = keys.compactMap({ obj(usage, $0) }).first, let pct = num(w["percent"]) ?? num(w["usedPercent"]) else { continue }
        if str(w, "status") == "rate-limited" || pct >= 100 { depleted = true }
        let pace = win.flatMap { paceFromReset(w["resetsAt"], windowSecs: $0) } ?? paceFromMonthlyReset(w["resetsAt"])
        q.append(pctRow(lbl, pct, w["resetsAt"], pace: pace))
    }
    return ProviderResult(id: "opencode", name: "OpenCode", tag: "Go", status: depleted ? "depleted" : "active", quotas: q,
                          summary: q.isEmpty ? "No active quota windows" : nil, source: "opencode-go", ms: elapsed(t0))
}

// MARK: - 8. Command Code

func resolveCommandCodeKey() -> String? {
    if let env = ProcessInfo.processInfo.environment["COMMANDCODE_API_KEY"]?.trimmingCharacters(in: .whitespacesAndNewlines), !env.isEmpty {
        return env
    }
    if let oc = readJSONFile("\(HOME)/.config/opencode/opencode.json") {
        if let k = str(obj(obj(oc, "providers"), "commandcode")?["settings"], "apiKey"), !k.isEmpty { return k }
        if let k = str(obj(obj(oc, "provider"), "commandcode")?["options"], "apiKey"), !k.isEmpty { return k }
    }
    if let auth = readJSONFile("\(HOME)/.local/share/opencode/auth.json"),
       let k = str(obj(auth, "commandcode"), "key"), !k.isEmpty {
        return k
    }
    return nil
}

func fetchCommandCode() async -> ProviderResult {
    let t0 = nowMs()
    guard let key = resolveCommandCodeKey() else {
        return errRes("commandcode", "Command Code", t0, "No Command Code API key found (set COMMANDCODE_API_KEY or configure opencode.json)")
    }
    let (code, res) = await httpJSON("https://api.commandcode.ai/alpha/billing/credits", headers: [
        "Authorization": "Bearer \(key)", "Accept": "application/json", "User-Agent": "ai-usage/2.0"
    ], timeout: 5)
    guard let d = res as? JObj else {
        return errRes("commandcode", "Command Code", t0, code == 0 ? "Could not reach Command Code API" : "HTTP \(code) from Command Code API")
    }

    let credits = obj(d, "credits")
    let monthly = num(credits?["monthlyCredits"]) ?? 0
    let purchased = num(credits?["purchasedCredits"]) ?? 0
    let free = num(credits?["freeCredits"]) ?? 0
    let totalCredits = monthly + purchased + free

    let wl = obj(d, "windowLimits")
    var q: [QuotaRow] = []
    var anyExceeded = (wl?["exceeded"] as? Bool == true)
    for (lbl, k, win) in [("5h", "fiveHour", 18000.0), ("Weekly", "weekly", 604800.0)] {
        if let w = obj(wl, k), let cap = num(w["cap"]), cap > 0 {
            let used = num(w["used"]) ?? 0
            if w["exceeded"] as? Bool == true { anyExceeded = true }
            let rts: Double? = {
                guard let raw = num(w["resetAt"]), raw > 0 else { return nil }
                return parseTS(raw)
            }()
            q.append(QuotaRow(
                label: lbl,
                usedPct: used / cap * 100,
                detail: "\(fmtUsd(used)) / \(fmtUsd(cap))",
                reset: rts.flatMap { fmtReset($0) },
                resetTs: rts,
                pacePct: rts.flatMap { paceFromReset($0, windowSecs: win) }
            ))
        }
    }

    let depleted = anyExceeded || (totalCredits <= 0 && credits?["belowThreshold"] as? Bool == true)
    let tag = totalCredits > 0 ? "\(fmtUsd(totalCredits)) left" : nil
    var subParts: [String] = []
    if purchased > 0 || free > 0 {
        if monthly > 0 { subParts.append("\(fmtUsd(monthly)) monthly") }
        if purchased > 0 { subParts.append("\(fmtUsd(purchased)) purchased") }
        if free > 0 { subParts.append("\(fmtUsd(free)) free") }
    }
    return ProviderResult(
        id: "commandcode",
        name: "Command Code",
        tag: tag,
        status: depleted ? "depleted" : "active",
        quotas: q,
        summary: q.isEmpty ? (totalCredits > 0 ? "\(fmtUsd(totalCredits)) remaining credits" : "No active quota windows") : nil,
        subline: subParts.isEmpty ? nil : subParts.joined(separator: "  ·  "),
        source: "commandcode-api",
        ms: elapsed(t0)
    )
}

// MARK: - Orchestrator

func fastCachedPayload(only: Set<String>?, ttl: Double, t0: Double) -> UsagePayload? {
    guard ttl > 0, let snap = readSnapshot(), Date().timeIntervalSince1970 - snap.ts < ttl, snap.augLimit == AUGMENT_LIMIT else { return nil }
    let ids = only == nil ? ALL_IDS : ALL_IDS.filter { only!.contains($0) }
    let byId = Dictionary(uniqueKeysWithValues: snap.providers.map { ($0.id, $0) })
    let picked = ids.compactMap { byId[$0] }
    guard picked.count == ids.count, picked.allSatisfy({ $0.error == nil }) else { return nil }
    return UsagePayload(elapsedMs: elapsed(t0), providers: picked)
}

func fetchAll(only: Set<String>? = nil, fresh: Bool = false, ttl: Double = 60, meta: MetaBox = MetaBox()) async -> UsagePayload {
    let t0 = nowMs()
    if !fresh, let hit = fastCachedPayload(only: only, ttl: ttl, t0: t0) { return hit }
    let ids = only == nil ? ALL_IDS : ALL_IDS.filter { only!.contains($0) }
    let ff = FirefoxCookies()
    var map: [String: ProviderResult] = [:]
    await withTaskGroup(of: (String, ProviderResult).self) { g in
        for id in ids {
            g.addTask {
                switch id {
                case "claude": return (id, await fetchClaude(ff: ff, meta: meta))
                case "devin": return (id, await fetchDevin())
                case "augment": return (id, await fetchAugment(ff: ff, meta: meta))
                case "codex": return (id, await fetchCodex(ff: ff, meta: meta))
                case "antigravity": return (id, await fetchAntigravity())
                case "grok": return (id, await fetchGrok(ff: ff, meta: meta))
                case "commandcode": return (id, await fetchCommandCode())
                default: return (id, await fetchOpenCode())
                }
            }
        }
        for await (id, r) in g { map[id] = r }
    }
    let ordered = ids.compactMap { map[$0] }
    if only == nil { writeSnapshot(SnapshotCache(ts: Date().timeIntervalSince1970, augLimit: AUGMENT_LIMIT, providers: ordered)) }
    meta.save()
    return UsagePayload(elapsedMs: elapsed(t0), providers: ordered)
}
