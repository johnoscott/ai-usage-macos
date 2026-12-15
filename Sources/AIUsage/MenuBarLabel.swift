import SwiftUI

/// How the menu bar item shows the vendors (the options in the feature 004 mockup).
enum MenuBarStyle: String, CaseIterable, Identifiable, Sendable {
    /// A: one gauge and the most-used limit across every vendor.
    case headline
    /// B / C: each vendor's mark and its own figure.
    case icons
    /// D: two thin bars stacked, one per vendor.
    case bars
    /// E: the bars with each vendor's figure.
    case barsWithFigures
    /// F: the most-used vendor's mark and figure; the others as small marks.
    case mostUsed

    var id: String { rawValue }

    var title: String {
        switch self {
        case .headline: "One headline"
        case .icons: "Each vendor"
        case .bars: "Bars"
        case .barsWithFigures: "Bars with figures"
        case .mostUsed: "Most-used vendor"
        }
    }
}

/// Everything the label shows.
struct LabelModel {
    var style: MenuBarStyle = .icons
    /// The most-used limit across every vendor.
    var headline: LimitWindow?
    var vendors: [UsageStore.VendorHeadline] = []
    var showTimeLeft = true
    /// Vendor marks and bars in their own colours rather than the menu bar's ink.
    var brandColours = false
    /// Some vendor couldn't update.
    var warning = false
    var now: Date = .now

    /// The style actually drawn: per-vendor styles need two vendors, else they fall back to the headline.
    var effectiveStyle: MenuBarStyle { vendors.count < 2 ? .headline : style }

    /// One colour throughout, so the image can be a template that macOS tints for light, dark and clicked.
    var isMonochrome: Bool {
        !warning && (effectiveStyle == .headline || !brandColours)
    }
}

/// Menu bar status item content.
///
/// `MenuBarExtra` labels only render a plain image or text, so the whole label is drawn into one image. When it is
/// all one colour it is a template image, which takes the menu bar's own colour in light and dark mode and when
/// clicked. Brand colours or the orange warning dot need a full-colour image instead, drawn in the menu bar's ink
/// for the current appearance (a full-colour image doesn't invert when clicked).
struct MenuBarLabel: View {
    var model: LabelModel
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        Image(nsImage: Self.render(model, ink: colorScheme == .dark ? .white : .black))
    }

    @MainActor
    static func render(_ model: LabelModel, ink: Color = .black) -> NSImage {
        let mono = model.isMonochrome
        let content = LabelContent(model: model, marks: Marks(load: true))
            .foregroundStyle(mono ? .black : ink)
        let renderer = ImageRenderer(content: content)
        renderer.scale = NSScreen.main?.backingScaleFactor ?? 2
        let image = renderer.nsImage ?? NSImage()
        image.isTemplate = mono
        return image
    }

    /// "3 DAYS LEFT", "1 DAY LEFT", "5 HRS LEFT", "1 HR LEFT", "40 MIN LEFT".
    static func timeLeftCaption(until date: Date?, now: Date = .now) -> String? {
        timeLeft(until: date, now: now).map { $0 == "RESETTING" ? $0 : $0 + " LEFT" }
    }

    /// "3 DAYS", "5 HRS", "40 MIN", "RESETTING": the short form under each vendor.
    static func timeLeft(until date: Date?, now: Date = .now) -> String? {
        guard let date else { return nil }
        let seconds = date.timeIntervalSince(now)
        guard seconds > 0 else { return "RESETTING" }
        let days = Int(seconds / 86_400)
        if days >= 1 { return days == 1 ? "1 DAY" : "\(days) DAYS" }
        let hours = Int(seconds / 3_600)
        if hours >= 1 { return hours == 1 ? "1 HR" : "\(hours) HRS" }
        return "\(max(1, Int(seconds / 60))) MIN"
    }
}

/// The vendors' marks, loaded once per render.
@MainActor
private struct Marks {
    var images: [String: NSImage] = [:]
    init(load: Bool) {
        for id in ["claude-code", "antigravity"] { images[id] = BrandIcon.image(for: id) }
    }
}

/// The drawn label, in the caller's foreground colour.
private struct LabelContent: View {
    var model: LabelModel
    var marks: Marks

    var body: some View {
        Group {
            switch model.effectiveStyle {
            case .headline: headline
            case .icons: icons
            case .bars: bars(figures: false)
            case .barsWithFigures: bars(figures: true)
            case .mostUsed: mostUsed
            }
        }
        .padding(.horizontal, 1)
        .frame(height: 22)
    }

    // A: gauge, percent, time left; the warning dot after the percent.
    private var headline: some View {
        let caption = model.showTimeLeft ? MenuBarLabel.timeLeftCaption(until: model.headline?.resetsAt, now: model.now) : nil
        return VStack(spacing: 0) {
            HStack(alignment: .center, spacing: 3) {
                SpeedoGauge(fraction: model.headline.map { $0.percent / 100 })
                    .frame(width: 15, height: caption == nil ? 9 : 8)
                Text(percentText(model.headline))
                    .font(.system(size: caption == nil ? 13 : 11, weight: .semibold))
                    .monospacedDigit()
                            .fixedSize()
                if model.warning { WarningDot() }
            }
            if let caption { CaptionText(caption) }
        }
    }

    // B / C: each vendor's mark and figure, with its own time left underneath.
    private var icons: some View {
        HStack(spacing: 7) {
            ForEach(model.vendors) { vendor in
                VStack(spacing: 0) {
                    HStack(spacing: 2.5) {
                        mark(vendor.id, size: 11)
                        Text(percentText(vendor.limit))
                            .font(.system(size: 11, weight: .semibold))
                            .monospacedDigit()
                            .fixedSize()
                        if vendor.failed { WarningDot() }
                    }
                    if model.showTimeLeft, let left = MenuBarLabel.timeLeft(until: vendor.limit?.resetsAt, now: model.now) {
                        CaptionText(left)
                    }
                }
            }
        }
    }

    // D / E: a thin bar per vendor, stacked.
    private func bars(figures: Bool) -> some View {
        VStack(alignment: .leading, spacing: figures ? 1 : 3) {
            ForEach(model.vendors) { vendor in
                HStack(spacing: 3) {
                    mark(vendor.id, size: figures ? 9 : 8)
                    MiniBar(fraction: (vendor.limit?.percent ?? 0) / 100,
                            colour: model.brandColours ? BrandIcon.colour(for: vendor.id) : nil)
                        .frame(width: figures ? 30 : 36, height: 3.5)
                    if figures {
                        Text(percentText(vendor.limit))
                            .font(.system(size: 8.5, weight: .bold))
                            .monospacedDigit()
                            .fixedSize()
                            .frame(width: 22, alignment: .leading)
                    }
                    if vendor.failed { WarningDot(size: 4) }
                }
            }
        }
    }

    // F: the vendor closest to its limit in full, the others as small faded marks.
    private var mostUsed: some View {
        let top = model.vendors.max { ($0.limit?.percent ?? -1) < ($1.limit?.percent ?? -1) }
        let caption = model.showTimeLeft ? MenuBarLabel.timeLeftCaption(until: top?.limit?.resetsAt, now: model.now) : nil
        return HStack(spacing: 5) {
            if let top {
                VStack(spacing: 0) {
                    HStack(spacing: 2.5) {
                        mark(top.id, size: 11)
                        Text(percentText(top.limit))
                            .font(.system(size: 11, weight: .semibold))
                            .monospacedDigit()
                            .fixedSize()
                        if top.failed { WarningDot() }
                    }
                    if let caption { CaptionText(caption) }
                }
            }
            ForEach(model.vendors.filter { $0.id != top?.id }) { vendor in
                mark(vendor.id, size: 9)
                    .opacity(0.6)
                    .overlay(alignment: .topTrailing) {
                        if vendor.failed { WarningDot(size: 4).offset(x: 3, y: -2) }
                    }
            }
        }
    }

    @ViewBuilder
    private func mark(_ id: String, size: CGFloat) -> some View {
        if let image = marks.images[id] {
            Image(nsImage: image)
                .renderingMode(model.brandColours ? .original : .template)
                .interpolation(.none)
                .resizable()
                .frame(width: size, height: size)
        } else {
            Image(systemName: "circle.fill").font(.system(size: size * 0.6))
        }
    }

    private func percentText(_ limit: LimitWindow?) -> String {
        limit.map { "\(Int($0.percent.rounded()))%" } ?? "–"
    }
}

private struct CaptionText: View {
    var text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text)
            .font(.system(size: 7, weight: .bold))
            .tracking(0.3)
            .fixedSize()
    }
}

private struct WarningDot: View {
    var size: CGFloat = 6
    var body: some View {
        Circle()
            .fill(Color.orange)
            .frame(width: size, height: size)
            .alignmentGuide(VerticalAlignment.center) { $0[.bottom] + 1 }
    }
}

/// A thin track and fill: the track faint in the foreground colour, the fill in the foreground or a brand colour.
private struct MiniBar: View {
    var fraction: Double
    var colour: Color?

    var body: some View {
        Canvas { context, size in
            let track = Path(roundedRect: CGRect(origin: .zero, size: size), cornerRadius: size.height / 2)
            var faint = context
            faint.opacity = 0.3
            faint.fill(track, with: .foreground)
            let value = min(max(fraction, 0), 1)
            guard value > 0 else { return }
            let width = max(size.height, size.width * value)
            let fill = Path(roundedRect: CGRect(x: 0, y: 0, width: width, height: size.height), cornerRadius: size.height / 2)
            context.fill(fill, with: colour.map { .color($0) } ?? .foreground)
        }
    }
}

/// Semicircle speedometer: faint track, solid arc up to `fraction`, and a needle, in the foreground colour.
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
            var faint = context
            faint.opacity = 0.35
            faint.stroke(arc(to: 1), with: .foreground, style: stroke)
            if fraction != nil, value > 0 {
                context.stroke(arc(to: value), with: .foreground, style: stroke)
            }

            // Needle from the hub towards the current value.
            let angle = Angle.degrees(180 + 180 * value).radians
            var needle = Path()
            needle.move(to: center)
            needle.addLine(to: CGPoint(x: center.x + cos(angle) * radius * 0.75,
                                       y: center.y + sin(angle) * radius * 0.75))
            context.stroke(needle, with: .foreground, style: StrokeStyle(lineWidth: 1.2, lineCap: .round))
            context.fill(Path(ellipseIn: CGRect(x: center.x - hub, y: center.y - hub, width: hub * 2, height: hub * 2)),
                         with: .foreground)
        }
    }
}
