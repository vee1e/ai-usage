import AppKit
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

private func pctColor(_ p: Double) -> Color {
    if p >= 85 { return Color(red: 0.98, green: 0.44, blue: 0.52) }
    if p >= 65 { return Color(red: 0.98, green: 0.75, blue: 0.24) }
    return Color(red: 0.20, green: 0.83, blue: 0.60)
}

private func pctGrad(_ p: Double) -> LinearGradient {
    let cols: [Color] = p >= 85
        ? [Color(red: 0.88, green: 0.11, blue: 0.28), Color(red: 0.98, green: 0.44, blue: 0.52)]
        : p >= 65
        ? [Color(red: 0.85, green: 0.47, blue: 0.04), Color(red: 0.98, green: 0.75, blue: 0.24)]
        : [Color(red: 0.06, green: 0.72, blue: 0.51), Color(red: 0.20, green: 0.83, blue: 0.60)]
    return LinearGradient(colors: cols, startPoint: .leading, endPoint: .trailing)
}

private func segColor(_ name: String) -> Color {
    switch name {
    case "green1": return Color(red: 0.20, green: 0.83, blue: 0.60) // emerald-mint
    case "green2": return Color(red: 0.43, green: 0.91, blue: 0.72) // soft mint
    case "green3": return Color(red: 0.02, green: 0.59, blue: 0.41) // deep emerald
    case "green4": return Color(red: 0.06, green: 0.72, blue: 0.51) // jade
    case "green5": return Color(red: 0.02, green: 0.47, blue: 0.34) // forest
    default: return Color(red: 0.20, green: 0.83, blue: 0.60)
    }
}

private struct ProviderCard: View {
    let p: ProviderResult

    private var accent: Color {
        if p.error != nil || p.status == "depleted" { return Color(red: 0.98, green: 0.44, blue: 0.52) }
        switch p.id {
        case "claude": return Color(red: 0.91, green: 0.53, blue: 0.38)
        case "devin": return Color(red: 0.18, green: 0.82, blue: 0.78)
        case "augment": return Color(red: 0.14, green: 0.82, blue: 0.92)
        case "codex": return Color(red: 0.20, green: 0.83, blue: 0.60)
        case "antigravity": return Color(red: 0.44, green: 0.68, blue: 1.0)
        case "grok": return Color(red: 0.92, green: 0.92, blue: 0.95)
        case "opencode": return Color(red: 0.70, green: 0.58, blue: 1.0)
        default: return Color(red: 0.60, green: 0.65, blue: 0.75)
        }
    }

    var body: some View {
        let hdrReset = (p.quotas.count == 1 && !p.quotas[0].detail.hasSuffix("% used")) ? p.quotas[0].reset : nil
        VStack(alignment: .leading, spacing: 11) {
            HStack(spacing: 8) {
                ZStack {
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(accent.opacity(0.14))
                        .frame(width: 24, height: 24)
                    if let img = ProviderIcons.image(p.id) {
                        Image(nsImage: img).renderingMode(.template).resizable().aspectRatio(contentMode: .fit)
                            .frame(width: 13, height: 13).foregroundStyle(accent)
                    } else {
                        Circle().fill(accent).frame(width: 7, height: 7)
                    }
                }
                Text(p.name)
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundStyle(Color(white: 0.96))
                if let tag = p.tag, !tag.isEmpty {
                    Text(tag)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(Color(white: 0.62))
                        .padding(.horizontal, 6).padding(.vertical, 2)
                        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 5, style: .continuous))
                        .lineLimit(1)
                }
                Spacer(minLength: 4)
                if p.status == "depleted" {
                    Text("depleted")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(Color(red: 0.98, green: 0.44, blue: 0.52))
                        .padding(.horizontal, 6).padding(.vertical, 2)
                        .background(Color(red: 0.98, green: 0.44, blue: 0.52).opacity(0.14), in: Capsule())
                } else if let r = hdrReset {
                    Text(r)
                        .font(.system(size: 10.5))
                        .foregroundStyle(Color(white: 0.42))
                        .lineLimit(1)
                }
            }

            if let err = p.error {
                Text(err).font(.system(size: 11.5)).foregroundStyle(Color(red: 0.98, green: 0.44, blue: 0.52)).fixedSize(horizontal: false, vertical: true)
            } else {
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(p.quotas) { q in
                        let pctOnly = q.detail.hasSuffix("% used"), cl = min(max(q.usedPct, 0), 100)
                        let metaText = pctOnly ? (q.reset ?? "") : q.detail
                        VStack(alignment: .leading, spacing: 5) {
                            HStack(alignment: .firstTextBaseline, spacing: 6) {
                                Text(q.label)
                                    .font(.system(size: 11.5, weight: .medium))
                                    .foregroundStyle(Color(white: 0.68))
                                Spacer(minLength: 6)
                                if !metaText.isEmpty {
                                    Text(metaText)
                                        .font(.system(size: 10.5, design: pctOnly ? .default : .monospaced))
                                        .foregroundStyle(Color(white: 0.44))
                                        .lineLimit(1)
                                }
                                Text(String(format: "%.1f%%", q.usedPct))
                                    .font(.system(size: 12.5, weight: .semibold, design: .monospaced))
                                    .foregroundStyle(pctColor(q.usedPct))
                            }
                            GeometryReader { g in
                                let w = g.size.width
                                ZStack(alignment: .leading) {
                                    Capsule().fill(Color.white.opacity(0.07))
                                    if let segs = q.segments, !segs.isEmpty {
                                        HStack(spacing: 2) {
                                            ForEach(segs) { s in
                                                let sw = max(4, w * (min(max(s.pct, 0), 100) / 100))
                                                Rectangle().fill(segColor(s.color)).frame(width: sw)
                                            }
                                        }.frame(maxWidth: w, alignment: .leading).clipShape(Capsule())
                                    } else {
                                        let f = cl > 0 ? max(4, w * (cl / 100)) : 0
                                        if f > 0 { Capsule().fill(pctGrad(cl)).frame(width: min(w, f)) }
                                    }
                                }
                            }.frame(height: 7)
                            if let segs = q.segments, !segs.isEmpty {
                                HStack(spacing: 12) {
                                    ForEach(segs) { s in
                                        HStack(spacing: 5) {
                                            Circle().fill(segColor(s.color)).frame(width: 6, height: 6)
                                            Text("\(s.label) \(Int(s.pct.rounded()))%")
                                                .font(.system(size: 10.5, weight: .medium))
                                                .foregroundStyle(Color(white: 0.56))
                                        }
                                    }
                                }.padding(.top, 1)
                            }
                        }
                    }
                }
                if let s = p.summary, !s.isEmpty {
                    Text(s).font(.system(size: 11.5)).foregroundStyle(Color(white: 0.50)).fixedSize(horizontal: false, vertical: true)
                }
                if let sub = p.subline, !sub.isEmpty {
                    Text(sub).font(.system(size: 10.5)).foregroundStyle(Color(white: 0.44)).lineLimit(2).fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color(red: 0.067, green: 0.067, blue: 0.082), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Color.white.opacity(0.07), lineWidth: 1))
    }
}

private struct PopoverView: View {
    @ObservedObject var store: UsageStore
    private static let tf: DateFormatter = { let f = DateFormatter(); f.dateFormat = "HH:mm"; return f }()
    private let cols = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        let active = store.providers.filter { !$0.quotas.isEmpty || $0.error != nil }
        let inactive = store.providers.filter { $0.quotas.isEmpty && $0.error == nil }

        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 10) {
                Text("AI Usage")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(Color(white: 0.98))
                if store.isLoading {
                    ProgressView().controlSize(.small).scaleEffect(0.7)
                } else if let t = store.lastUpdated {
                    Text("Updated \(Self.tf.string(from: t))")
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(Color(white: 0.42))
                }
                Spacer()
                Button { store.refresh() } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "arrow.clockwise").font(.system(size: 10.5, weight: .medium))
                        Text("Refresh").font(.system(size: 11, weight: .medium))
                    }
                    .foregroundStyle(Color(white: 0.72))
                    .padding(.horizontal, 9).padding(.vertical, 5)
                    .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous).stroke(Color.white.opacity(0.08), lineWidth: 1))
                }
                .buttonStyle(.plain).disabled(store.isLoading)
            }

            if store.providers.isEmpty {
                HStack { Spacer(); ProgressView("Loading usage...").controlSize(.small); Spacer() }.padding(.vertical, 36)
            } else {
                LazyVGrid(columns: cols, spacing: 12) {
                    ForEach(active) { p in ProviderCard(p: p) }
                }
                ForEach(inactive) { p in
                    HStack(spacing: 8) {
                        if let img = ProviderIcons.image(p.id) {
                            Image(nsImage: img).renderingMode(.template).resizable().aspectRatio(contentMode: .fit)
                                .frame(width: 13, height: 13).foregroundStyle(Color(red: 0.70, green: 0.58, blue: 1.0))
                        }
                        Text(p.name).font(.system(size: 12.5, weight: .semibold)).foregroundStyle(Color(white: 0.82))
                        if let tag = p.tag, !tag.isEmpty {
                            Text(tag).font(.system(size: 10, weight: .medium)).foregroundStyle(Color(white: 0.50))
                                .padding(.horizontal, 6).padding(.vertical, 2)
                                .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 5, style: .continuous))
                        }
                        Spacer()
                        if let s = p.summary { Text(s).font(.system(size: 11.5)).foregroundStyle(Color(white: 0.46)) }
                    }
                    .padding(.horizontal, 14).padding(.vertical, 10)
                    .background(Color(red: 0.067, green: 0.067, blue: 0.082), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(Color.white.opacity(0.06), lineWidth: 1))
                }
            }

            HStack(spacing: 10) {
                Text(store.elapsedMs.map { "\($0)ms · auto-sync 5m" } ?? "auto-sync 5m")
                    .font(.system(size: 10.5, design: .monospaced))
                    .foregroundStyle(Color(white: 0.34))
                Spacer()
                Text("esc close · ⌘R refresh · ⌘Q quit")
                    .font(.system(size: 10.5))
                    .foregroundStyle(Color(white: 0.34))
            }
        }
        .padding(22)
        .frame(width: 740)
        .background(Color(red: 0.031, green: 0.031, blue: 0.043).opacity(0.96))
    }
}

private final class InstantPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

@MainActor
private final class AppDelegate: NSObject, NSApplicationDelegate {
    private var panel: InstantPanel!
    private var hosting: NSHostingView<PopoverView>!
    private let store = UsageStore()
    private var activity: NSObjectProtocol?
    private var sigSource: DispatchSourceSignal?
    private var clickMonitor: Any?
    private var keyMonitor: Any?
    private var lastToggle: Double = 0

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        activity = ProcessInfo.processInfo.beginActivity(
            options: .userInitiatedAllowingIdleSystemSleep,
            reason: "Instant AI Usage HUD"
        )
        ProviderIcons.warmUp()

        let hv = NSHostingView(rootView: PopoverView(store: store))
        hv.translatesAutoresizingMaskIntoConstraints = false
        hosting = hv

        let ve = NSVisualEffectView()
        ve.material = .hudWindow; ve.blendingMode = .behindWindow; ve.state = .active
        ve.wantsLayer = true; ve.layer?.cornerRadius = 18; ve.layer?.masksToBounds = true
        ve.layer?.borderWidth = 1; ve.layer?.borderColor = NSColor.white.withAlphaComponent(0.11).cgColor
        ve.addSubview(hv)
        NSLayoutConstraint.activate([
            hv.topAnchor.constraint(equalTo: ve.topAnchor), hv.bottomAnchor.constraint(equalTo: ve.bottomAnchor),
            hv.leadingAnchor.constraint(equalTo: ve.leadingAnchor), hv.trailingAnchor.constraint(equalTo: ve.trailingAnchor),
        ])

        let p = InstantPanel(contentRect: NSRect(x: 0, y: 0, width: 740, height: 420),
                             styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        p.appearance = NSAppearance(named: .darkAqua)
        p.isOpaque = false; p.backgroundColor = .clear; p.hasShadow = true; p.hidesOnDeactivate = false
        p.level = .floating; p.animationBehavior = .none; p.isMovableByWindowBackground = true
        p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        p.contentView = ve
        panel = p

        store.onUpdate = { [weak self] in self?.resizePanel(keepTop: true) }
        store.start()
        resizePanel(keepTop: false)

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

    func applicationDidBecomeActive(_ notification: Notification) {
        if panel.isVisible && Date().timeIntervalSince1970 - lastToggle > 0.25 {
            closePanel()
        }
    }

    func application(_ application: NSApplication, open urls: [URL]) { toggle() }

    func applicationDidHide(_ notification: Notification) { closePanel() }

    private func resizePanel(keepTop: Bool) {
        hosting.layoutSubtreeIfNeeded()
        let size = NSSize(width: 740, height: max(180, hosting.fittingSize.height))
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
        lastToggle = Date().timeIntervalSince1970
        centerOnActiveScreen()
        panel.orderFrontRegardless()
        panel.makeKey()
        NSApp.deactivate()
        clickMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            Task { @MainActor in self?.closePanel() }
        }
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
        lastToggle = Date().timeIntervalSince1970
        panel.orderOut(nil)
        if let m = clickMonitor { NSEvent.removeMonitor(m); clickMonitor = nil }
        if let m = keyMonitor { NSEvent.removeMonitor(m); keyMonitor = nil }
    }

    private func toggle() {
        guard Date().timeIntervalSince1970 - lastToggle > 0.15 else { return }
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
