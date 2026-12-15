import AppKit

/// `AIUsage --print`: fetch every provider once and print the result, no UI.
enum DebugPrint {
    static func run(_ providers: [any UsageProvider]) async {
        for provider in providers {
            print("== \(provider.displayName)")
            do {
                let s = try await provider.fetch()
                print("  plan: \(s.plan ?? "-")")
                for l in s.limits {
                    let reset = l.resetsAt.map { " resets \($0.formatted(.iso8601))" } ?? ""
                    print("  \(l.label): \(String(format: "%.1f", l.percent))%\(l.isActive ? "" : " (inactive)")\(reset)")
                }
                if let sp = s.spend {
                    print("  extra usage: \(sp.used) / \(sp.limit.map { "\($0)" } ?? "-") \(sp.currency) enabled=\(sp.enabled)")
                }
                for b in s.breakdown { print("  share: \(b.label) \(b.percent)%") }
                if let c = s.credits { print("  AI credits: \(c.remaining.formatted())") }
            } catch {
                print("  error: \(error.localizedDescription)")
            }
        }
    }

    /// Draw sample labels at 4x onto white so the template image is visible.
    @MainActor
    static func renderLabels(to path: String) {
        let now = Date()
        func limit(_ percent: Double, _ hours: Double) -> LimitWindow {
            LimitWindow(id: "l\(percent)", label: "", percent: percent, resetsAt: now.addingTimeInterval(hours * 3600))
        }
        let vendors: [UsageStore.VendorHeadline] = [.init(id: "claude-code", limit: limit(58, 30), failed: false),
                                                    .init(id: "antigravity", limit: limit(12, 2), failed: false)]
        let models: [LabelModel] = MenuBarStyle.allCases.map {
            LabelModel(style: $0, headline: limit(58, 30), vendors: vendors, now: now)
        } + [LabelModel(style: .headline, headline: limit(91, 5), vendors: vendors, showTimeLeft: false, now: now),
             LabelModel(style: .headline, headline: nil, vendors: [], now: now)]
        let images = models.map { MenuBarLabel.render($0) }
        let gap: CGFloat = 12
        let width = images.map(\.size.width).reduce(0, +) + gap * CGFloat(images.count + 1)
        let height: CGFloat = 30
        let zoom: CGFloat = 4
        let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(width * zoom), pixelsHigh: Int(height * zoom),
                                      bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                      colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        bitmap.size = NSSize(width: width, height: height)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
        NSColor.white.setFill()
        NSRect(x: 0, y: 0, width: width, height: height).fill()
        var x = gap
        for image in images {
            image.draw(in: NSRect(x: x, y: (height - image.size.height) / 2, width: image.size.width, height: image.size.height))
            NSColor.red.withAlphaComponent(0.3).setStroke()
            NSRect(x: x, y: (height - 22) / 2, width: image.size.width, height: 22).frame(withWidth: 0.25)
            x += image.size.width + gap
        }
        NSGraphicsContext.restoreGraphicsState()
        try? bitmap.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
        print("wrote \(path)")
    }
}
