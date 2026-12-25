import AppKit
import QuartzCore
import SwiftUI

private enum ProviderIcons {
    private static let b64: [String: String] = [
        "claude": "iVBORw0KGgoAAAANSUhEUgAAADAAAAAwCAYAAABXAvmHAAAFf0lEQVRo3u3ZfayWZR0H8A8HPJwOqBsojkxFc75MM9KJLXLoapYWm7rpKptZzTYKceqcm72Yi4211Zy6oW2phROVLIXN6UR709SZWFKNQRClHVFRzhGBAwLn8Y/fde+5nvvcD+eF5xH/ON/t3p5zXdd93b/36/u7DmMYwxhGg0lYgnexBpcM452pmIsjDrTwMA+7UEvPKkzbx/pDcB/6cT8OPZDCd+CBTPga9uDyfbwzN1N4O85upTAjxQD+VRobj8tEaFXhTHSm39vReyAVgMfwemnss5pbNo/7zXiziSxfwk34ajJKW/FjjWFUw1IcVFo3Hr/J1jyBrtKacfge3klrevHFdiswHS+WFHgLZ5XWdeGpbM0dFXt9KxO+eB4wDC8MFUJHJMt8Bx8vzW3CLSI5C0zFN0v7dmmsOuX8uRA/FZUqx3rs3R8Ld+IXmUVeNtit3XikZLnNGr0wHevSXD8+n82dhY0Gh+Imgz05YnwEf6wQ7to0V+BsETr5urswIc2fJBK+hldxfBo/Cn+pEH6nOGdagoUVH3gvCfixtKYDt5XWvI3ZaX62OLFreBaTRbm9t2LvWtqrU4twGG7FtooPPSNKJ5xscCgsSXMXYXca+1VS+Icivst7PoHDWyV8gQn4CtZWfPA1zMdE3Fia603W/3Y2dh2+jL6KvdbjU60WPscp+G1mzXJIzRacKJ/7Jb6ffu8Sh9TqCuG34WvtFL7A5GTx/1YI8RweLo2tFeSt4EtbVMf9z9ST/gPBTDxU4Y0q7zQTunie1pzJdokyfAY+jYNbqcQkUe6qvDHcZ6vgP8V+x+E8XIXFWCm82CvyZkW7vPGwCJGRKvByEvZ2cea8Ig67ZuvXlD8+rkKgz+FEwU3eETX8XewQVHhXenZnT7egENfjmBEov9fQfGdbUmy14EfLh1Jgg3ClJNyeTOgd4qTclizVJ07nTeK0nYlvGMxIh4t+vCHOlDX4J/6Bf4vTfhA3qsr8xViAKWl+gkbq0CoMCA+/KgjeKrwkeNNmUQCGRJUHJogwmJYE7xbZ3ykSbXKycKeoEt3pnQ7Bc+YYXjPShz/geXGIFXRjXPLE9jRW/O5rgxEbMBMPJssOJ4HzpN+rHqZFiG5BT1JulaAfh7VD8GME6espCTSUAn/GIjyO/2m85ah6BgQTaBmm4Lsifssn8t+GocBWUbUOxgxcgB+I/mKdCJvyO9tbIXgXLsafSpZ+EzcLV29NYz1DWLY/vTMx2/8gHIlzRO+xFH8X4Xn+/go/SzToOzS6dqUgc18QZbAmyvHPRTXZWbLoQKbYbtEDNLvsGi9a1Yn2A5NxNf5fsmAPbkgfPzZZquiqrkjeqKXxW9QTfEBczeShdq82XTueJIhbXjX2CF4yK1NwWTZ/Z7LYPenvJ8Xh+NdszUZxm/dYNrYCR7dS+A7RWeVW3ygodcEMx+FH6vnwrIjhLlHna8kAxIXVzmyv3+EE3J29/3tBZVqmwO0iXt8S3P600ppL1e90XhcHmWTJDZlHJKWWljy5QByGi9SJ3HP4ZKuUOBznJsHLlOKMTMj3kjAF5qj30j/Jxk/N3iluKk5PxrpSPc9Wix6gbZiuHiI1/Lqk4LxsbkHp3Xkam5/lIo/gM6LJqeFR+1l9mqFL46XXC+IwyrFYveKU+91JIi/yULo6m/+oCN2F2tRqzhchUzQZs0rz3ere2Sm6rDJOFTS5UGK1xtZyvNHT8n3iKEGwioo0p2LNDPVWs0/8f6AKX1c/FDeL+6URYTTu2Yv/iBi+TlCKMo5Xt2a/qFJVWIZPiPL6krjR+0AwRXiiGa5RD411IuGbYaIouaO6cRhtgmxJTzP0iuTtSOv2xSJ3iZ73Q4Vpguf3iluHMYxhDG3C+1rGToEPxakFAAAAAElFTkSuQmCC",
        "devin": "iVBORw0KGgoAAAANSUhEUgAAADAAAAAwCAYAAABXAvmHAAAC20lEQVRo3u3ZS2hVVxQG4C+mtRorWmvqC184kE6sHdRoQVCJIoIT0UEH0kEFwSpK6USpM2fioNhRERGEqCiI1YGPia+BD3yBVnRSsJgQErUa2/hoooN9guFybu45956Tewf3h8WZnL33/6+199rrrEMdddSRFB9jOU6jB0fxLUZUm1gpNGIR9qMb7wZZO37D12ioNtE44guxL4Z4oXVgL+bXgpBGfIPf0VWCeKG141d8VU0he9GZknickG2qdD76KyQ/YFcwNm+ycR7KMvS5b6OaT4F1ARWgMef5cxcwDVMTvjsJSzE7i4WzyEADtluIRDE0YyOuoxcP8UulQrIU8C92xUSiGT8IqbYvZtwD7MDMUmTj0lwvRlXigRiH/BmR7cBELMA8fFRi7H0cwCH8nXTBTbgpuwstC7uLnzA9qYgp2Io7KRbpF4q+R9Ezawf0R45NhWn4GfeGmLhPOISbhSJuVvTcHHku62iUhRnYLhyuwR65IWy5L4qM+xJXa0HAAGZjJ05hCyYnGLNayEY1IWAAI1O8+zlu5yWg3Jv4Tcp3X2XluUKUysOFaMIytOACLuF1iTFzMScvAUkxGqtwwof9/ByHI0HFttQEHFHFQzwKK3EcL4tM+BxtaBVu2abo2YqT4kuF3AV8ghU4JvSAkkzcI1x8F4RDm3RcGutIQr41CvuLHAiUa91Ce2dRIdm4Yq5T8YupXDwVCrMu4VzMFb4BSuEZ/hBaPNfwf5LFsvRcXxTNFnwqZL0moQG2B4+LjPsHB7FY+kyZqYA2jBtirXlCI6x9EPE2LBF6sWUhK/JPhLq/FBqE3uqPEfE0t3yuAm4J+z1X5PlR/1rCQ1erAoYFdQFVmnvIRU5LVy7H4Q0u47/hEFGI8fgO5yMiaTLPK5zBGoypBvlCIetxEW8TED+LtcKNW1P4DN8LHy+FEenFOawzDD8zKkWz8Nvor4j8PWwQIlVHHXVUCe8BuCdDrggpNdIAAAAASUVORK5CYII=",
        "augment": "iVBORw0KGgoAAAANSUhEUgAAADAAAAAwCAYAAABXAvmHAAADD0lEQVRo3u3Yv49UVRQH8M9MQH7/SIQYAxELOwsKKiEWijUJiZUmJBrstPUfmBAtJBZWVhAotOFHrQVuYmwoqBTdSos14ceCEZd1WHbG4p6Xec6+eXN3dgdY8r7Jy3sz99zvOef+OudcGjRo0KDBM4YTuINZvB7PbPx3Yr2VbZqCA69gH3bFGw7hBRzYCA78E+8eltGK7z4W1ltZewoOLIaxS/g3nqVo624EB5bCgS4ehkPd+O/ReiubxhJajoHpheHFEmpH2zPvwE1cwm3cDQcuSxv6l/VW1sqQaeMlvGj0kmtJG/QPaQltlpbM49JAtUptr2J7yFShh3nciu+JsRtn8Kt0js/XPHP4KIPzdMjWcd0JnWfChonxicERmPN0Mjg7q+Dr4eM6sro9sBnHDTbhRVxTvexa0olzLcOBr/AztlW0FYa/hVPB+w6+NjiKs7EDPwXhAxxdLcEacCx09vFj2FKJujjQMhjtYmSeFMr6amPVNALZE0XjwNPGc+1AzsZtSYFm6wS6t0bfcdlArQ11DuyQihJSSrA41H4AZ/E9ruJdeTPaDtmr+C44hgudRYM0ZLeaY7QKr+E9nJfS3z5+wJ6SzJZoL0fNu1LgG4fjUrpQ7nsuOAvsxYxBCn4e74dtYzEzRD4nRcZhJ+esDP1fZPCfreg3V2Hc2/hzSG5mmKxqyuf9v/TbEiNSxpLq6uphhgNVMl0ri509Uh1dYAH3Mvjtl9KGTnTq47pBgV443pHWaTE6v+FwBv/hkC36PQ6u8mDuC539cLgjpRf7cxwosBc3guQ+jgy175RS4wv4sqK9Dkeiz4Xg2FnR/lfovmHlCshCOZn7G2+MkMspiqyy79HQ2Q8b1pzM1WEtSV5O31o7nutIvCHQOPC0kZvMtU3nDmkUNpVs648THIVH0uUU6Q7nU7xpdFG/gCv4fYxxh3DS6KOxJx3Z2+P3bWu4U/1QupzNvQb5PIPzs1XwdaVAN9EMwLc4iA/wsjSt5Rlold4PpMuocZgN2V01MstSgncO30w6+g0aNGjQYCz+AwfJ+MEmH19WAAAAAElFTkSuQmCC",
        "codex": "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",
        "antigravity": "iVBORw0KGgoAAAANSUhEUgAAADAAAAAwCAYAAABXAvmHAAACWUlEQVRo3u3Yu2vTURTA8U/TB7YWKkqrqFVRFB8VsSoKjiKCg+DoY5Eizi4KbsXBofgPKPhYRHAR3F0VHbSLi1QdRCxaX61VW9s43ERDCMkvJre/BvKFsyTwu99zb3LPOT+aNGkSkz5sjLlAJnIC7eho5AR6sa6RE9iAgZgLtEVOYCe2CBs1H2OBmCfQgf0YxPKI60RjK95iGodiLRLzBI5gDTpxLOI6UViBR8jmYgyb05aqhjOYLUggi8tpSyVlLZ4VyWfxDvvSlqtEK66WkM/HffSkLVmO05gqk8AchnOJLjoOC9dmtkJM4VzasqXkXyaQz8cEhsRvZSrSilOS7XxxTOISlqYlvxojOZFq5fMxizvYvpDiPTiJpzWIF8cYzmNVLOk2bMJZPMSvOsrnY16oHxeELnZJErGWEp/15YR7sR47hAI0KAwnLUkeXCPjGBVOeRRv8B4zue/+Uuo+XokuoaJuw27sQr/480OeTv9G0Rn8ELraDD5X+7BMLqmjuOb/bpyk8Qn3cEI47fZ670yLMCKOCEdaL/FJ3MJBkV8CFHIAD4T2oBb5J8K8UPfdTsIyobcp1/+U64tuivzWIgmtQm8zUYX8T1xBd9ryhQxJVpXncvIL9ltPSkbobX5XSOCGFPufSnTjbhn5x0I9WdQM4HUJ+a9CLWkILpZI4LqFq+Q1048XBfLj2Ju2VLUMFyRw2yKdg8uxBx+FZux42jL/Q5cwO4wJrxijEPNPNS30OV8U9fCNkgA8xzehuDVkAq+EYSQasW+GDL7jQ8wFYjIjdJ5NmjSJxB+OiDDujeEKtgAAAABJRU5ErkJggg==",
        "grok": "iVBORw0KGgoAAAANSUhEUgAAADAAAAAwCAYAAABXAvmHAAAEeklEQVRo3u3Za4hVVRQH8N84Wk6+KsuKIlNKirJQM0ylUj/Yw8iEHkiERQ/Kgj6YFCoWVARhFL3s8aEHEWmQVkZPosSMHlgUiqVSalpWlJa9ndOHvU/7zLkzOnPnXqdg/nA+3Lv247/3Xmev/1qHbnSjG2UsQtbO5ysMrwOHC7EjzrEdUzvS+QR81oFFPIneNSQ/Gmvj2H9hLnp2dJCLsTMO8guWYXHhWYIfov0PXFkj8kOxsrA5D6KpmoF64aECwZloQGPhuRm7Ypv1Ou9KA+PG5OSXxP+qxmCsknx9ZMk+AC8VJnwOfaucq0nY7XyslcJpdBpTpZfpxUi6iFFxcbm/Xl/FHD0wJ/bP8IXwHtQEjbg7DrwLN7XS5hr8GdtswskdnGMGfo79t2FKrcjnOBzvxQm+xeklexOelo6/tZNqC5OxNfbbqXaXQQXOxI9xorcxqGQ/Fmukk5rdjjFHFPr8jVuEE68LGnCHtMt3Cr5bxHTp6t2KcbsZbzCWF8Z7FH3qRT7HIGH3M/yEc0v2XlreJK9r/Ro8QIglebtlKk+0bpiA7+LEH8WdLOJIfBjtzZhfsu+LewvkP8Axe4t8jnmRXIaF2KdkP0c4oSwudmL8v0F4N/IbawNO3dvk4UC8Fkn8iktK9h5avi/vCC4yXRBmGb7XQYFWa4zFlkhmLY4r2Q/GW9KttAQb4+/fcG1Xks8xS9JCz2C/kv00fKOlct0lnE6H1WU90B8vSDJiZittZhcWmeEp1eulumCU5BobVWqY/lhaWMD96hisqsV1khB7GfuX7CPwZbTvwLSuJlxGHykNbRaUZRlXC3lFho8xpKtJlzEc66S7f0LJ3iT4f+5KDwuR+z+Fy4S4kAk659CSfRhWS/FjelcTLmOkFBsy3KVS8F0kCb7VcVH/CRwmRef82Y7zSu164r5CmyfUtqJRFfpFIjmpDdIur8JRpfZH4P1o/x2XdyX5nkJkzYPVp0IsWFhY0CMqBd9ZUoK0TqhFdQlmCtomw2ZJeQ7BJ5L2ubTUrwG3FRa5yF5IaMo4XypubVd5q0yTkvXPcXzJfhDetHspUjeMFXw9E/T9jcKuFtGoZfLyrMpdHicl9a3VnuqCYVLWleEeIdNqDcUXtq260Swhqc8E3dS/nuQHCTlsTn6xkOPuDmdLGdpmnFKy98PzktyeVS/yffBYgfxyIQfeE3oIVYy83yutLPokySW3qEOq2YhbpaNeI6jM9uIQqYzSLOTVZVwhCb5XhdS1ZrhKy5rP5CrGmCTkwnlOPKlk743HC4ucWyvyU4SaZSZcizM6MdZ8yZVWCBKkiKOljyvbcEZnyY8WqsX5LTJHpUDrCAbijcIiFqjM0C4QPqq0VcZsN4ZKRd1OfS0poXj37xACYhkLCvPerjLG/Iu28tOBwhea3E+X4oY4YWexSdBQEwW/P1G4+8cIAXKMUN0eLmio4YIoXN/eCfpqWeNcofYp4AChDN/eD4nvqixjtol5gszN8DXG15h8jvFSnXVPTzMeqBOPbnTjf41/AH1xixfidYjWAAAAAElFTkSuQmCC",
        "opencode": "iVBORw0KGgoAAAANSUhEUgAAADAAAAAwCAYAAABXAvmHAAAAvElEQVRo3u3YsQ3CMBhE4ZfIiA0YBqVkGKagYCVa6syQGVghiFDgOoWvOFncJ6WM4+coKX6IiD0LsJmvZW+Do/uEVAlwS4Bb9wFFvP8DrPx+dy0G4IBwkGrADNyBt/D8GzC5Al7AE+0NXJUNqN/AIB5CqWvYAuwS4JYAtwS4JcAtAW4JcEuAWwLcEuCmBmy0TySo97YOBAB9KnECLkJEqWvYAs7AA32wZQsYgaO4hryBriXALQFu3QdE/Lsvz6syZoNSXdQAAAAASUVORK5CYII=",
    ]
    private static var cache: [String: NSImage] = [:]

    static func image(_ id: String) -> NSImage? {
        if let hit = cache[id] { return hit }
        guard let s = b64[id], let d = Data(base64Encoded: s), let img = NSImage(data: d) else { return nil }
        img.isTemplate = true; cache[id] = img; return img
    }
    static func warmUp() { for id in b64.keys { _ = image(id) } }
}

@MainActor
private final class UsageStore: ObservableObject {
    @Published var providers: [ProviderResult] = []
    @Published var elapsedMs: Int?
    @Published var lastUpdated: Date?
    @Published var isLoading = false
    var onUpdate: (() -> Void)?
    private let meta = MetaBox()
    private var timer: Timer?

    func start() {
        if let snap = readSnapshot() {
            providers = snap.providers
            lastUpdated = Date(timeIntervalSince1970: snap.ts)
            onUpdate?()
        }
        refresh()
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 300, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.refresh() }
        }
        timer?.tolerance = 30
    }

    func refreshIfStale(_ maxAge: TimeInterval = 90) {
        if let last = lastUpdated, Date().timeIntervalSince(last) < maxAge { return }
        refresh()
    }

    func refresh() {
        guard !isLoading else { return }
        isLoading = true
        let box = meta
        Task.detached(priority: .userInitiated) {
            let payload = await fetchAll(fresh: true, meta: box)
            await MainActor.run {
                self.providers = payload.providers; self.elapsedMs = payload.elapsedMs
                self.lastUpdated = Date(); self.isLoading = false; self.onUpdate?()
            }
        }
    }
}

// Design tokens: solid obsidian ledger, studio-emerald/ochre/crimson, zero blur/pills/card-walls.
private enum Theme {
    static let track   = Color.white.opacity(0.14)
    static let rule    = Color.white.opacity(0.13)
    static let ink     = Color.white.opacity(0.96)
    static let sub     = Color.white.opacity(0.76)
    static let muted   = Color.white.opacity(0.46)
    static let accent  = Color(red: 0.322, green: 0.659, blue: 0.471) // #52A878
    static let warn    = Color(red: 0.831, green: 0.580, blue: 0.227) // #D4943A
    static let crit    = Color(red: 0.851, green: 0.325, blue: 0.373) // #D9535F
}

private func pctColor(_ p: Double) -> Color { p >= 85 ? Theme.crit : p >= 65 ? Theme.warn : Theme.ink }
private func barColor(_ p: Double) -> Color { p >= 85 ? Theme.crit : p >= 65 ? Theme.warn : Theme.accent }

private func segColor(_ name: String) -> Color {
    switch name {
    case "green1": return Color(red: 0.322, green: 0.659, blue: 0.471) // #52A878
    case "green2": return Color(red: 0.494, green: 0.769, blue: 0.608) // #7EC49B
    case "green3": return Color(red: 0.176, green: 0.431, blue: 0.306) // #2D6E4E
    case "green4": return Color(red: 0.239, green: 0.549, blue: 0.388) // #3D8C63
    case "green5": return Color(red: 0.125, green: 0.322, blue: 0.227) // #20523A
    default: return Theme.accent
    }
}

private func fmtExactCountdown(_ ts: Double, now: Date) -> String {
    let rem = max(0, Int(ts - now.timeIntervalSince1970))
    if rem == 0 { return "0s" }
    let d = rem / 86400, h = (rem % 86400) / 3600, m = (rem % 3600) / 60, s = rem % 60
    if d > 0 { return String(format: "%dd %02dh %02dm %02ds", d, h, m, s) }
    if h > 0 { return String(format: "%dh %02dm %02ds", h, m, s) }
    return String(format: "%dm %02ds", m, s)
}

private struct ResetLabel: View {
    let text: String
    let ts: Double?
    let width: CGFloat?
    @State private var hovering = false

    var body: some View {
        Group {
            if hovering, let ts {
                TimelineView(.periodic(from: .now, by: 1.0)) { ctx in
                    Text(fmtExactCountdown(ts, now: ctx.date))
                        .font(.system(size: 11.5, design: .monospaced))
                        .foregroundStyle(Theme.ink)
                }
            } else {
                Text(text)
                    .font(.system(size: 11.5))
                    .foregroundStyle(Theme.muted)
            }
        }
        .lineLimit(1)
        .frame(width: width, height: 15, alignment: .trailing)
        .contentShape(Rectangle())
        .onHover { hovering = $0 }
    }
}

private struct ProviderRow: View {
    let p: ProviderResult

    private var iconTint: Color {
        (p.error != nil || p.status == "depleted") ? Theme.crit : Theme.sub
    }

    var body: some View {
        let isEnded = p.quotas.isEmpty && p.error == nil
        let hdrQuota = (p.quotas.count == 1 && !p.quotas[0].detail.hasSuffix("% used")) ? p.quotas[0] : nil

        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .center, spacing: 8) {
                if let img = ProviderIcons.image(p.id) {
                    Image(nsImage: img).renderingMode(.template).resizable().aspectRatio(contentMode: .fit)
                        .frame(width: 14, height: 14).foregroundStyle(iconTint)
                } else {
                    Circle().fill(iconTint).frame(width: 7, height: 7)
                }
                Text(p.name)
                    .font(.system(size: 13.5, weight: .medium))
                    .foregroundStyle(isEnded ? Theme.sub : Theme.ink)
                if let tag = p.tag, !tag.isEmpty {
                    Text(tag)
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.muted)
                }
                if p.status == "depleted" {
                    Text("Depleted")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Theme.crit)
                }
                Spacer()
                if isEnded, let s = p.summary {
                    Text(s).font(.system(size: 12)).foregroundStyle(Theme.muted)
                } else if let hq = hdrQuota, let r = hq.reset {
                    ResetLabel(text: r, ts: hq.resetTs, width: nil)
                }
            }

            if let err = p.error {
                Text(err).font(.system(size: 12)).foregroundStyle(Theme.crit).padding(.leading, 22)
            } else if !p.quotas.isEmpty {
                VStack(alignment: .leading, spacing: 7) {
                    ForEach(p.quotas) { q in
                        let pctOnly = q.detail.hasSuffix("% used"), cl = min(max(q.usedPct, 0), 100)
                        let rightMeta = pctOnly ? (q.reset ?? "") : q.detail
                        VStack(alignment: .leading, spacing: 5) {
                            HStack(spacing: 14) {
                                Text(q.label)
                                    .font(.system(size: 12))
                                    .foregroundStyle(Theme.sub)
                                    .frame(width: 82, alignment: .leading)
                                    .lineLimit(1)

                                GeometryReader { g in
                                    let w = g.size.width
                                    ZStack(alignment: .leading) {
                                        RoundedRectangle(cornerRadius: 3, style: .continuous).fill(Theme.track)
                                        if let segs = q.segments, !segs.isEmpty {
                                            HStack(spacing: 2) {
                                                ForEach(segs) { s in
                                                    let sw = max(3, w * (min(max(s.pct, 0), 100) / 100))
                                                    Rectangle().fill(segColor(s.color)).frame(width: sw)
                                                }
                                            }
                                            .clipShape(RoundedRectangle(cornerRadius: 3, style: .continuous))
                                            .frame(maxWidth: w, alignment: .leading)
                                            .clipShape(RoundedRectangle(cornerRadius: 3, style: .continuous))
                                        } else {
                                            let f = cl > 0 ? max(3, w * (cl / 100)) : 0
                                            if f > 0 { RoundedRectangle(cornerRadius: 3, style: .continuous).fill(barColor(cl)).frame(width: min(w, f)) }
                                        }
                                        if let pace = q.pacePct, pace > 1, pace < 99 {
                                            let px = w * (pace / 100)
                                            RoundedRectangle(cornerRadius: 0.75, style: .continuous)
                                                .fill(Color.white.opacity(0.95))
                                                .frame(width: 1.75, height: 11)
                                                .shadow(color: Color.black.opacity(0.85), radius: 1.5)
                                                .position(x: px, y: 3.5)
                                        }
                                    }
                                }.frame(height: 7)

                                Text(String(format: "%.1f%%", q.usedPct))
                                    .font(.system(size: 12.5, weight: .medium, design: .monospaced))
                                    .foregroundStyle(pctColor(q.usedPct))
                                    .frame(width: 48, alignment: .trailing)

                                if pctOnly {
                                    ResetLabel(text: rightMeta, ts: q.resetTs, width: 148)
                                } else {
                                    Text(rightMeta)
                                        .font(.system(size: 11.5, design: .monospaced))
                                        .foregroundStyle(Theme.sub)
                                        .frame(width: 148, alignment: .trailing)
                                        .lineLimit(1)
                                }
                            }
                            if let segs = q.segments, !segs.isEmpty {
                                HStack(spacing: 14) {
                                    ForEach(segs) { s in
                                        HStack(spacing: 5) {
                                            RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                                                .fill(segColor(s.color)).frame(width: 7, height: 7)
                                            Text("\(s.label) \(Int(s.pct.rounded()))%")
                                                .font(.system(size: 11))
                                                .foregroundStyle(Theme.muted)
                                        }
                                    }
                                }.padding(.leading, 96)
                            }
                        }
                    }
                }.padding(.leading, 22)
            }
        }
    }
}

private struct PopoverView: View {
    @ObservedObject var store: UsageStore
    private static let tf: DateFormatter = { let f = DateFormatter(); f.dateFormat = "HH:mm"; return f }()

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .center, spacing: 10) {
                Text("AI Usage")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Theme.ink)
                Spacer()
                if store.isLoading {
                    ProgressView().controlSize(.small).scaleEffect(0.65).frame(height: 16)
                } else if let t = store.lastUpdated {
                    Text(Self.tf.string(from: t))
                        .font(.system(size: 11.5, design: .monospaced))
                        .foregroundStyle(Theme.muted)
                }
                Button { store.refresh() } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(Theme.sub)
                }
                .buttonStyle(.plain)
                .disabled(store.isLoading)
                .help("Refresh (⌘R)")
            }
            .frame(height: 20)
            .padding(.bottom, 14)

            Rectangle().fill(Theme.rule).frame(height: 1)

            if store.providers.isEmpty {
                HStack { Spacer(); ProgressView("Loading usage...").controlSize(.small); Spacer() }.padding(.vertical, 36)
            } else {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(Array(store.providers.enumerated()), id: \.element.id) { idx, p in
                        ProviderRow(p: p)
                            .padding(.vertical, 13)
                        if idx < store.providers.count - 1 {
                            Rectangle().fill(Theme.rule).frame(height: 1)
                        }
                    }
                }
            }
        }
        .padding(.horizontal, 28)
        .padding(.top, 22)
        .padding(.bottom, 12)
        .frame(width: 680)
    }
}

private final class InstantPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

@MainActor
private final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    private var panel: InstantPanel!
    private var hosting: NSHostingView<PopoverView>!
    private let store = UsageStore()
    private var activity: NSObjectProtocol?
    private var sigSource: DispatchSourceSignal?
    private var keyMonitor: Any?
    private var lastToggle: Double = 0
    private var shownAt: Double = 0
    private var didActivateApp = false
    private var dismissing = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        activity = ProcessInfo.processInfo.beginActivity(
            options: .userInitiatedAllowingIdleSystemSleep,
            reason: "Instant AI Usage HUD"
        )
        ProviderIcons.warmUp()

        let initRect = NSRect(x: 0, y: 0, width: 680, height: 480)
        let hv = NSHostingView(rootView: PopoverView(store: store))
        hv.frame = initRect
        hv.autoresizingMask = [.width, .height]
        hv.wantsLayer = true
        hv.layer?.backgroundColor = NSColor.clear.cgColor
        hosting = hv

        let container: NSView
        if let glassCls = NSClassFromString("NSGlassEffectView") as? NSView.Type {
            let root = NSView(frame: initRect)
            root.autoresizingMask = [.width, .height]
            root.wantsLayer = true
            root.layer?.cornerRadius = 18
            root.layer?.cornerCurve = .continuous
            root.layer?.masksToBounds = true
            root.layer?.borderWidth = 1
            root.layer?.borderColor = NSColor(calibratedWhite: 1.0, alpha: 0.14).cgColor

            let g = glassCls.init(frame: initRect)
            g.autoresizingMask = [.width, .height]
            g.setValue(0 as Int, forKey: "style")
            g.setValue(CGFloat(18), forKey: "cornerRadius")
            g.setValue(NSColor(calibratedWhite: 0.0, alpha: 0.14), forKey: "tintColor")
            if g.responds(to: Selector(("setEffectIsInteractive:"))) { g.setValue(false, forKey: "effectIsInteractive") }
            g.setValue(hv, forKey: "contentView")
            root.addSubview(g)
            container = root
        } else {
            let ve = NSVisualEffectView(frame: initRect)
            ve.autoresizingMask = [.width, .height]
            ve.material = .hudWindow; ve.blendingMode = .behindWindow; ve.state = .active
            ve.wantsLayer = true; ve.layer?.cornerRadius = 18; ve.layer?.cornerCurve = .continuous; ve.layer?.masksToBounds = true
            ve.layer?.borderWidth = 1; ve.layer?.borderColor = NSColor(calibratedWhite: 1.0, alpha: 0.14).cgColor
            ve.addSubview(hv)
            container = ve
        }

        let p = InstantPanel(contentRect: initRect,
                             styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        p.delegate = self
        p.appearance = NSAppearance(named: .darkAqua)
        p.becomesKeyOnlyIfNeeded = false
        p.isOpaque = false; p.backgroundColor = .clear; p.hasShadow = false; p.hidesOnDeactivate = false; p.acceptsMouseMovedEvents = true
        p.level = .popUpMenu; p.animationBehavior = .none; p.isMovableByWindowBackground = true
        p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        p.contentView = container
        panel = p

        store.onUpdate = { [weak self] in self?.resizePanel(keepTop: true) }
        store.start()
        resizePanel(keepTop: false)

        // Invisible WindowServer + GPU IOSurface warmup so first open never flashes black
        p.alphaValue = 0; p.ignoresMouseEvents = true
        p.orderBack(nil); p.displayIfNeeded(); CATransaction.flush(); p.orderOut(nil)
        p.alphaValue = 1; p.ignoresMouseEvents = false

        signal(SIGUSR1, SIG_IGN)
        let sig = DispatchSource.makeSignalSource(signal: SIGUSR1, queue: .main)
        sig.setEventHandler { [weak self] in self?.toggle() }
        sig.resume()
        sigSource = sig

        if !CommandLine.arguments.contains("--background") { openPanel() }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        toggle(); return false
    }

    func application(_ application: NSApplication, open urls: [URL]) { toggle() }

    func applicationDidHide(_ notification: Notification) { closePanel() }

    func windowDidResignKey(_ notification: Notification) {
        if dismissing || !panel.isVisible { return }
        if Date().timeIntervalSince1970 - shownAt < 0.15 {
            DispatchQueue.main.async { [weak self] in
                guard let self, !self.dismissing, self.panel.isVisible else { return }
                self.panel.makeKeyAndOrderFront(nil)
                if !self.panel.isKeyWindow {
                    self.didActivateApp = true
                    NSApp.activate(ignoringOtherApps: true)
                    self.panel.makeKeyAndOrderFront(nil)
                }
            }
            return
        }
        closePanel()
    }

    private func resizePanel(keepTop: Bool) {
        hosting.layoutSubtreeIfNeeded()
        let size = NSSize(width: 680, height: max(180, hosting.fittingSize.height))
        if keepTop && panel.isVisible {
            let old = panel.frame
            panel.setFrame(NSRect(x: old.origin.x, y: old.maxY - size.height, width: size.width, height: size.height), display: true)
        } else {
            panel.setContentSize(size)
        }
    }

    private func centerOnActiveScreen() {
        let mouse = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { NSMouseInRect(mouse, $0.frame, false) } ?? NSScreen.main
        let vis = screen?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        let sz = panel.frame.size
        let x = vis.midX - sz.width / 2
        let y = vis.minY + (vis.height - sz.height) * 0.56
        panel.setFrameOrigin(NSPoint(x: x.rounded(), y: y.rounded()))
    }

    private func openPanel() {
        dismissing = false
        didActivateApp = false
        lastToggle = Date().timeIntervalSince1970
        shownAt = lastToggle
        centerOnActiveScreen()
        panel.makeKeyAndOrderFront(nil)
        if !panel.isKeyWindow {
            didActivateApp = true
            NSApp.activate(ignoringOtherApps: true)
            panel.makeKeyAndOrderFront(nil)
        }
        panel.displayIfNeeded()
        CATransaction.flush()

        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] ev in
            if ev.keyCode == 53 { self?.closePanel(); return nil }
            if ev.modifierFlags.contains(.command) {
                if ev.charactersIgnoringModifiers == "r" { self?.store.refresh(); return nil }
                if ev.charactersIgnoringModifiers == "q" { NSApp.terminate(nil); return nil }
            }
            return ev
        }
        DispatchQueue.main.async { [weak self] in self?.store.refreshIfStale(90) }
    }

    private func closePanel() {
        guard panel.isVisible else { return }
        dismissing = true
        lastToggle = Date().timeIntervalSince1970
        panel.orderOut(nil)
        if didActivateApp {
            didActivateApp = false
            NSApp.hide(nil)
        }
        if let m = keyMonitor { NSEvent.removeMonitor(m); keyMonitor = nil }
    }

    private func toggle() {
        guard Date().timeIntervalSince1970 - lastToggle > 0.20 else { return }
        panel.isVisible ? closePanel() : openPanel()
    }
}

@main
@MainActor
struct AIUsageBarMain {
    static func main() {
        let app = NSApplication.shared, del = AppDelegate()
        app.delegate = del
        withExtendedLifetime(del) { app.run() }
    }
}
