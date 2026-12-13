import SwiftUI

/// Menu bar status item content.
///
/// `MenuBarExtra` labels only render a plain image/text, so the two-row layout
/// (gauge + percent on top, tiny "1 DAY LEFT" caption below) is drawn into a
/// single template image. Template images take the menu bar's own colour in
/// light/dark mode and when highlighted.
///
/// With `warning` set (a vendor could not be updated) the label gains an orange dot. A template image can
/// only be one colour, so that image is drawn in full colour instead, in the menu bar's ink for the current
/// appearance.
struct MenuBarLabel: View {
    var percent: Double?
    var resetsAt: Date?
    var showCaption: Bool
    var warning: Bool = false
    var now: Date = .now
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        Image(nsImage: Self.render(percent: percent,
                                   caption: showCaption ? Self.timeLeftCaption(until: resetsAt, now: now) : nil,
                                   warning: warning,
                                   ink: colorScheme == .dark ? .white : .black))
    }

    /// `ink` is used only for a warning image; otherwise the image is a black template.
    @MainActor
    static func render(percent: Double?, caption: String?, warning: Bool = false, ink: Color = .black) -> NSImage {
        let content = LabelContent(percent: percent, caption: caption, warning: warning)
            .foregroundStyle(warning ? ink : .black)
        let renderer = ImageRenderer(content: content)
        renderer.scale = NSScreen.main?.backingScaleFactor ?? 2
        let image = renderer.nsImage ?? NSImage()
        image.isTemplate = !warning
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

/// The drawn label, in the caller's foreground colour, plus an orange dot when `warning` is set.
private struct LabelContent: View {
    var percent: Double?
    var caption: String?
    var warning: Bool

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .center, spacing: 3) {
                SpeedoGauge(fraction: percent.map { $0 / 100 })
                    .frame(width: 15, height: caption == nil ? 9 : 8)
                Text(percent.map { "\(Int($0.rounded()))%" } ?? "–")
                    .font(.system(size: caption == nil ? 13 : 11, weight: .semibold))
                    .monospacedDigit()
                if warning {
                    Circle()
                        .fill(Color.orange)
                        .frame(width: 6, height: 6)
                        .alignmentGuide(VerticalAlignment.center) { $0[.bottom] + 1 }
                }
            }
            if let caption {
                Text(caption)
                    .font(.system(size: 7, weight: .bold))
                    .tracking(0.3)
                    .fixedSize()
            }
        }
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
