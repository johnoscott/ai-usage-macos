import AppKit
import SwiftUI

/// Each vendor's small mark: the pixel-art icons Deckosaurus uses for its Claude Code and Antigravity tabs,
/// copied in as SVG text so they need no resource bundle. They only say which numbers are whose.
/// Claude is a trademark of Anthropic PBC; Google Antigravity is a trademark of Google LLC.
enum BrandIcon {
    /// The mark for a provider id, in full colour; nil for a vendor without one (use its SF Symbol).
    @MainActor
    static func image(for providerID: String) -> NSImage? {
        if let cached = cache[providerID] { return cached }
        guard let svg = svgs[providerID], let image = NSImage(data: Data(svg.utf8)) else { return nil }
        cache[providerID] = image
        return image
    }

    /// The vendor's colour, for bars drawn in brand colours.
    static func colour(for providerID: String) -> Color {
        switch providerID {
        case "claude-code": Color(red: 0.851, green: 0.467, blue: 0.341)   // #D97757
        case "antigravity": Color(red: 0.259, green: 0.522, blue: 0.957)   // #4285F4
        default: .accentColor
        }
    }

    @MainActor private static var cache: [String: NSImage] = [:]

    private static let svgs: [String: String] = [
        "claude-code": ##"<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 32 32" width="32" height="32"><title>Claude Code</title><defs><mask id="cc-eyes"><rect width="32" height="32" fill="#fff"/><rect x="8.40" y="10.64" width="1.95" height="2.33" fill="#000"/><rect x="21.70" y="10.64" width="1.95" height="2.33" fill="#000"/></mask></defs><g mask="url(#cc-eyes)"><rect x="6.50" y="7.60" width="19.05" height="13.35" fill="#d97757"/><rect x="2.70" y="13.30" width="26.65" height="3.85" fill="#d97757"/><rect x="6.50" y="20.90" width="1.95" height="3.85" fill="#d97757"/><rect x="10.30" y="20.90" width="1.95" height="3.85" fill="#d97757"/><rect x="19.80" y="20.90" width="1.95" height="3.85" fill="#d97757"/><rect x="23.60" y="20.90" width="1.95" height="3.85" fill="#d97757"/></g></svg>"##,
        "antigravity": ##"<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 18 18" width="18" height="18"><title>Antigravity</title><g shape-rendering="crispEdges"><rect x="8" y="4" width="1" height="1" fill="rgb(243,154,46)"/><rect x="9" y="4" width="1" height="1" fill="rgb(243,154,46)"/><rect x="7" y="5" width="1" height="1" fill="rgb(229,152,54)"/><rect x="8" y="5" width="1" height="1" fill="rgb(231,148,55)"/><rect x="9" y="5" width="1" height="1" fill="rgb(232,144,55)"/><rect x="10" y="5" width="1" height="1" fill="rgb(234,140,56)"/><rect x="6" y="6" width="1" height="1" fill="rgb(211,157,60)"/><rect x="7" y="6" width="1" height="1" fill="rgb(215,149,61)"/><rect x="8" y="6" width="1" height="1" fill="rgb(218,141,63)"/><rect x="9" y="6" width="1" height="1" fill="rgb(222,134,64)"/><rect x="10" y="6" width="1" height="1" fill="rgb(225,126,66)"/><rect x="11" y="6" width="1" height="1" fill="rgb(229,118,67)"/><rect x="6" y="7" width="1" height="1" fill="rgb(178,160,74)"/><rect x="7" y="7" width="1" height="1" fill="rgb(183,151,77)"/><rect x="8" y="7" width="1" height="1" fill="rgb(188,143,80)"/><rect x="9" y="7" width="1" height="1" fill="rgb(192,134,82)"/><rect x="10" y="7" width="1" height="1" fill="rgb(197,126,85)"/><rect x="11" y="7" width="1" height="1" fill="rgb(202,117,88)"/><rect x="5" y="8" width="1" height="1" fill="rgb(137,173,83)"/><rect x="6" y="8" width="1" height="1" fill="rgb(143,163,87)"/><rect x="7" y="8" width="1" height="1" fill="rgb(149,154,91)"/><rect x="8" y="8" width="1" height="1" fill="rgb(156,144,96)"/><rect x="9" y="8" width="1" height="1" fill="rgb(162,135,100)"/><rect x="10" y="8" width="1" height="1" fill="rgb(169,125,105)"/><rect x="11" y="8" width="1" height="1" fill="rgb(175,116,109)"/><rect x="12" y="8" width="1" height="1" fill="rgb(181,106,113)"/><rect x="5" y="9" width="1" height="1" fill="rgb(119,169,116)"/><rect x="6" y="9" width="1" height="1" fill="rgb(124,161,120)"/><rect x="7" y="9" width="1" height="1" fill="rgb(130,153,125)"/><rect x="10" y="9" width="1" height="1" fill="rgb(146,127,140)"/><rect x="11" y="9" width="1" height="1" fill="rgb(152,119,145)"/><rect x="12" y="9" width="1" height="1" fill="rgb(157,111,149)"/><rect x="5" y="10" width="1" height="1" fill="rgb(100,165,149)"/><rect x="6" y="10" width="1" height="1" fill="rgb(105,157,154)"/><rect x="11" y="10" width="1" height="1" fill="rgb(128,122,180)"/><rect x="12" y="10" width="1" height="1" fill="rgb(133,114,185)"/><rect x="4" y="11" width="1" height="1" fill="rgb(93,169,184)"/><rect x="5" y="11" width="1" height="1" fill="rgb(95,164,187)"/><rect x="6" y="11" width="1" height="1" fill="rgb(96,158,190)"/><rect x="11" y="11" width="1" height="1" fill="rgb(106,133,205)"/><rect x="12" y="11" width="1" height="1" fill="rgb(107,127,208)"/><rect x="13" y="11" width="1" height="1" fill="rgb(109,122,211)"/><rect x="4" y="12" width="1" height="1" fill="rgb(89,166,225)"/><rect x="5" y="12" width="1" height="1" fill="rgb(88,163,225)"/><rect x="12" y="12" width="1" height="1" fill="rgb(81,140,231)"/><rect x="13" y="12" width="1" height="1" fill="rgb(80,137,231)"/><rect x="3" y="13" width="1" height="1" fill="rgb(100,182,240)"/><rect x="4" y="13" width="1" height="1" fill="rgb(97,178,240)"/><rect x="5" y="13" width="1" height="1" fill="rgb(94,173,241)"/><rect x="12" y="13" width="1" height="1" fill="rgb(75,143,243)"/><rect x="13" y="13" width="1" height="1" fill="rgb(72,138,244)"/><rect x="14" y="13" width="1" height="1" fill="rgb(69,134,244)"/><rect x="3" y="14" width="1" height="1" fill="rgb(110,195,255)"/><rect x="4" y="14" width="1" height="1" fill="rgb(105,189,255)"/><rect x="13" y="14" width="1" height="1" fill="rgb(63,140,255)"/><rect x="14" y="14" width="1" height="1" fill="rgb(58,134,255)"/></g></svg>"##,
    ]
}
