import SwiftUI

/// Menu bar status item content.
///
/// `MenuBarExtra` labels only render a plain image/text, so the two-row layout
/// (gauge + percent on top, tiny "1 DAY LEFT" caption below) is drawn into a
/// single template image. Template images take the menu bar's own colour in
/// light/dark mode and when highlighted.
struct MenuBarLabel: View {
    var percent: Double?
    var resetsAt: Date?
    var showCaption: Bool
    var now: Date = .now

    var body: some View {
        Image(nsImage: Self.render(percent: percent,
                                   caption: showCaption ? Self.timeLeftCaption(until: resetsAt, now: now) : nil))
    }

    @MainActor
    static func render(percent: Double?, caption: String?) -> NSImage {
        let content = LabelContent(percent: percent, caption: caption)
        let renderer = ImageRenderer(content: content)
        renderer.scale = NSScreen.main?.backingScaleFactor ?? 2
        let image = renderer.nsImage ?? NSImage()
        image.isTemplate = true
        return image
    }

    /// "3 DAYS LEFT", "1 DAY LEFT", "5 HRS LEFT", "1 HR LEFT", "40 MIN LEFT".
    static func timeLeftCaption(until date: Date?, now: Date = .now) -> String? {
        guard let date else { return nil }
        let seconds = date.timeIntervalSince(now)
        guard seconds > 0 else { return "RESETTING" }
        let days = Int(seconds / 86_400)
        if days >= 1 { return days == 1 ? "1 DAY LEFT" : "\(days) DAYS LEFT" }
        let hours = Int(seconds / 3_600)
        if hours >= 1 { return hours == 1 ? "1 HR LEFT" : "\(hours) HRS LEFT" }
        return "\(max(1, Int(seconds / 60))) MIN LEFT"
    }
}

/// The drawn label. Black on clear; the template flag supplies the real colour.
private struct LabelContent: View {
    var percent: Double?
    var caption: String?

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .center, spacing: 3) {
                SpeedoGauge(fraction: percent.map { $0 / 100 })
                    .frame(width: 15, height: caption == nil ? 9 : 8)
                Text(percent.map { "\(Int($0.rounded()))%" } ?? "–")
                    .font(.system(size: caption == nil ? 13 : 11, weight: .semibold))
                    .monospacedDigit()
            }
            if let caption {
                Text(caption)
                    .font(.system(size: 7, weight: .bold))
                    .tracking(0.3)
                    .fixedSize()
            }
        }
        .foregroundStyle(.black)
        .padding(.horizontal, 1)
        .frame(height: 22)
    }
}

/// Semicircle speedometer: faint track, solid arc up to `fraction`, and a needle.
private struct SpeedoGauge: View {
    var fraction: Double?

    var body: some View {
        Canvas { context, size in
            let line: CGFloat = 1.6
            let hub: CGFloat = 1.4
            let radius = min(size.width / 2, size.height - hub) - line / 2
            let center = CGPoint(x: size.width / 2, y: size.height - hub)
            let value = min(max(fraction ?? 0, 0), 1)

            func arc(to end: Double) -> Path {
                var path = Path()
                path.addArc(center: center, radius: radius,
                            startAngle: .degrees(180), endAngle: .degrees(180 + 180 * end),
                            clockwise: false)
                return path
            }

            let stroke = StrokeStyle(lineWidth: line, lineCap: .round)
            context.stroke(arc(to: 1), with: .color(.black.opacity(0.35)), style: stroke)
            if fraction != nil, value > 0 {
                context.stroke(arc(to: value), with: .color(.black), style: stroke)
            }

            // Needle from the hub towards the current value.
            let angle = Angle.degrees(180 + 180 * value).radians
            var needle = Path()
            needle.move(to: center)
            needle.addLine(to: CGPoint(x: center.x + cos(angle) * radius * 0.75,
                                       y: center.y + sin(angle) * radius * 0.75))
            context.stroke(needle, with: .color(.black), style: StrokeStyle(lineWidth: 1.2, lineCap: .round))
            context.fill(Path(ellipseIn: CGRect(x: center.x - hub, y: center.y - hub, width: hub * 2, height: hub * 2)),
                         with: .color(.black))
        }
    }
}
