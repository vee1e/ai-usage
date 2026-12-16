import AppKit
import SwiftUI

struct QuotaRow: Codable, Identifiable {
    let label: String
    let usedPct: Double
    let detail: String
    let reset: String?

    var id: String { "\(label)-\(detail)" }
}

struct ProviderResult: Codable, Identifiable {
    let id: String
    let name: String
    let tag: String?
    let status: String?
    let quotas: [QuotaRow]
    let summary: String?
    let subline: String?
    let source: String?
    let ms: Int
    let error: String?
}

struct UsagePayload: Codable {
    let elapsedMs: Int
    let providers: [ProviderResult]
}

@MainActor
final class UsageStore: ObservableObject {
    @Published var providers: [ProviderResult] = []
    @Published var elapsedMs: Int?
    @Published var lastUpdated: Date?
    @Published var isLoading = false
    @Published var globalError: String?

    var onStatusChange: ((Bool) -> Void)?

    private let cliPath = NSString("~/.local/bin/ai-usage").expandingTildeInPath
    private var timer: Timer?

    init() {}

    func start() {
        refresh()
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 300, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.refresh()
            }
        }
    }

    func refreshIfStale(maxAge: TimeInterval = 60) {
        if let last = lastUpdated, Date().timeIntervalSince(last) < maxAge {
            return
        }
        refresh()
    }

    func refresh() {
        guard !isLoading else { return }
        isLoading = true
        globalError = nil

        let path = cliPath
        DispatchQueue.global(qos: .utility).async {
            let proc = Process()
            proc.executableURL = URL(fileURLWithPath: path)
            proc.arguments = ["--json"]

            var env = ProcessInfo.processInfo.environment
            let extraPath = "/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin"
            env["PATH"] = extraPath + ":" + (env["PATH"] ?? "")
            proc.environment = env

            let outPipe = Pipe()
            let errPipe = Pipe()
            proc.standardOutput = outPipe
            proc.standardError = errPipe

            do {
                try proc.run()
                let data = outPipe.fileHandleForReading.readDataToEndOfFile()
                let errData = errPipe.fileHandleForReading.readDataToEndOfFile()
                proc.waitUntilExit()

                if !data.isEmpty, let decoded = try? JSONDecoder().decode(UsagePayload.self, from: data) {
                    let allFailed = !decoded.providers.isEmpty && decoded.providers.allSatisfy { $0.error != nil }
                    Task { @MainActor in
                        self.providers = decoded.providers
                        self.elapsedMs = decoded.elapsedMs
                        self.lastUpdated = Date()
                        self.isLoading = false
                        self.onStatusChange?(allFailed)
                    }
                } else {
                    let msg = String(data: errData, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines)
                    Task { @MainActor in
                        self.globalError = (msg?.isEmpty == false) ? msg : "Failed to run ai-usage (exit \(proc.terminationStatus))"
                        self.isLoading = false
                        self.onStatusChange?(true)
                    }
                }
            } catch {
                Task { @MainActor in
                    self.globalError = error.localizedDescription
                    self.isLoading = false
                    self.onStatusChange?(true)
                }
            }
        }
    }
}

struct UsageBar: View {
    let pct: Double

    private var clamped: Double { min(max(pct, 0), 100) }

    private var fillColor: Color {
        if clamped >= 85 { return .red }
        if clamped >= 65 { return .orange }
        return .green
    }

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let filled = clamped > 0 ? max(3, w * (clamped / 100)) : 0
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.primary.opacity(0.11))
                if filled > 0 {
                    Capsule()
                        .fill(fillColor)
                        .frame(width: min(w, filled))
                }
            }
        }
        .frame(height: 5)
    }
}

struct ProviderSection: View {
    let provider: ProviderResult

    private var accentColor: Color {
        if provider.error != nil || provider.status == "depleted" { return .red }
        switch provider.id {
        case "claude": return Color(red: 0.85, green: 0.47, blue: 0.34)
        case "devin": return .teal
        case "augment": return Color(red: 0.06, green: 0.78, blue: 0.84)
        case "codex": return Color(red: 0.06, green: 0.64, blue: 0.50)
        case "antigravity": return Color(red: 0.38, green: 0.65, blue: 0.98)
        case "grok": return .primary
        case "opencode": return Color(red: 0.65, green: 0.55, blue: 0.98)
        default: return .accentColor
        }
    }

    private func pctColor(_ pct: Double) -> Color {
        if pct >= 85 { return .red }
        if pct >= 65 { return .orange }
        return .green
    }

    private func isRedundantPctDetail(_ detail: String) -> Bool {
        detail.hasSuffix("% used")
    }

    // When a provider has one quota row with a non-percentage detail (e.g. "$12.00 / $100.00"),
    // hoist its reset label cleanly onto the right side of the header row.
    private var headerReset: String? {
        guard provider.quotas.count == 1,
              let q = provider.quotas.first,
              !isRedundantPctDetail(q.detail) else {
            return nil
        }
        return q.reset
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                ProviderIconView(id: provider.id, tint: accentColor, size: 14)
                Text(provider.name)
                    .font(.system(size: 12.5, weight: .semibold))
                if let tag = provider.tag, !tag.isEmpty {
                    Text(tag)
                        .font(.system(size: 10.5))
                        .foregroundStyle(.secondary)
                }
                if provider.status == "depleted" {
                    Text("depleted")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(.red)
                } else if provider.id == "augment", provider.status == "active" {
                    Text("active")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(.green)
                }
                Spacer()
                if let reset = headerReset {
                    Text(reset)
                        .font(.system(size: 10.5))
                        .foregroundStyle(.secondary)
                }
            }

            if let err = provider.error {
                Text(err)
                    .font(.system(size: 11))
                    .foregroundStyle(.red)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.leading, 20)
            } else {
                ForEach(provider.quotas) { q in
                    let rightText: String = isRedundantPctDetail(q.detail)
                        ? (q.reset ?? "")
                        : q.detail

                    HStack(spacing: 8) {
                        Text(q.label)
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                            .frame(width: 68, alignment: .leading)
                            .lineLimit(1)

                        UsageBar(pct: q.usedPct)
                            .frame(minWidth: 96)

                        Text(String(format: "%.1f%%", q.usedPct))
                            .font(.system(size: 11, weight: .medium, design: .monospaced))
                            .foregroundStyle(pctColor(q.usedPct))
                            .frame(width: 42, alignment: .trailing)

                        Text(rightText)
                            .font(.system(size: 10.5, design: isRedundantPctDetail(q.detail) ? .default : .monospaced))
                            .foregroundStyle(isRedundantPctDetail(q.detail) ? Color.secondary : Color.primary.opacity(0.85))
                            .frame(width: 126, alignment: .trailing)
                            .lineLimit(1)
                    }
                    .padding(.leading, 20)
                }

                if let summary = provider.summary, !summary.isEmpty {
                    Text(summary)
                        .font(.system(size: 11))
                        .foregroundStyle(.primary.opacity(0.85))
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.leading, 20)
                }

                if let sub = provider.subline, !sub.isEmpty {
                    Text(sub)
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.leading, 20)
                }
            }
        }
    }
}

struct PopoverView: View {
    @ObservedObject var store: UsageStore

    private static let timeFmt: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        return f
    }()

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .center) {
                Text("AI Usage")
                    .font(.system(size: 13.5, weight: .semibold))
                Spacer()
                if store.isLoading {
                    ProgressView()
                        .controlSize(.small)
                        .scaleEffect(0.75)
                } else if let updated = store.lastUpdated {
                    Text("Updated \(Self.timeFmt.string(from: updated))")
                        .font(.system(size: 10.5))
                        .foregroundStyle(.secondary)
                }
                Button {
                    store.refresh()
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 11, weight: .medium))
                }
                .buttonStyle(.borderless)
                .disabled(store.isLoading)
                .help("Refresh now")
            }

            Divider()

            if let err = store.globalError, store.providers.isEmpty {
                Text(err)
                    .font(.system(size: 12))
                    .foregroundStyle(.red)
            } else if store.providers.isEmpty {
                HStack {
                    Spacer()
                    ProgressView("Loading usage...")
                        .controlSize(.small)
                    Spacer()
                }
                .padding(.vertical, 16)
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(Array(store.providers.enumerated()), id: \.element.id) { idx, p in
                        ProviderSection(provider: p)
                        if idx < store.providers.count - 1 {
                            Divider().opacity(0.4)
                        }
                    }
                }
            }

            Divider()

            HStack {
                if let ms = store.elapsedMs {
                    Text("\(ms)ms · every 5m")
                        .font(.system(size: 10))
                        .foregroundStyle(.tertiary)
                } else {
                    Text("Refreshes every 5m")
                        .font(.system(size: 10))
                        .foregroundStyle(.tertiary)
                }
                Spacer()
                Button("Quit") {
                    NSApp.terminate(nil)
                }
                .buttonStyle(.borderless)
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .frame(width: 416)
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private var popover: NSPopover!
    private let store = UsageStore()

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let btn = statusItem.button {
            btn.image = ProviderIcons.menuBarIcon(hasError: false)
            btn.title = ""
            btn.toolTip = "AI Usage"
            btn.action = #selector(togglePopover(_:))
            btn.target = self
        }

        store.onStatusChange = { [weak self] hasError in
            self?.statusItem.button?.image = ProviderIcons.menuBarIcon(hasError: hasError)
        }
        store.start()

        let hosting = NSHostingController(rootView: PopoverView(store: store))
        hosting.sizingOptions = .preferredContentSize

        let pop = NSPopover()
        pop.behavior = .transient
        pop.animates = true
        pop.contentViewController = hosting
        popover = pop
    }

    @objc private func togglePopover(_ sender: AnyObject?) {
        guard let btn = statusItem.button else { return }
        if popover.isShown {
            popover.performClose(sender)
        } else {
            store.refreshIfStale(maxAge: 60)
            popover.show(relativeTo: btn.bounds, of: btn, preferredEdge: .minY)
            popover.contentViewController?.view.window?.makeKey()
        }
    }
}

@main
@MainActor
struct AIUsageBarMain {
    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        withExtendedLifetime(delegate) {
            app.run()
        }
    }
}
