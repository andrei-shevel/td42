import SwiftUI
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

/// Palette lifted from the prototype. Originally white-on-dark only; now every
/// color resolves per appearance so the app follows the system light/dark
/// setting. Dark keeps the near-black background and warm off-whites; light
/// flips to near-white surfaces with near-black ink.
enum Theme {
    static let background = Color(light: Color(hex: "F4F4F2"), dark: Color(hex: "0B0B0C"))
    static let ink = Color(light: Color(hex: "111113"), dark: Color(hex: "F4F4F2"))
    static let text = Color(light: Color(hex: "1A1A1C"), dark: Color(hex: "EDEDEB"))
    static let textDimmed = fg(0.3)
    static let hairline = fg(0.09)

    /// Foreground tint at a given opacity: white over dark surfaces, black over
    /// light ones. Replaces the prototype's hardcoded `Color.white.opacity(_)`.
    static func fg(_ opacity: Double) -> Color {
        Color(light: .black.opacity(opacity), dark: .white.opacity(opacity))
    }
}

extension Color {
    init(hex: String) {
        var cleaned = hex
        if cleaned.hasPrefix("#") { cleaned.removeFirst() }
        var value: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&value)
        self.init(
            red: Double((value >> 16) & 0xFF) / 255,
            green: Double((value >> 8) & 0xFF) / 255,
            blue: Double(value & 0xFF) / 255
        )
    }

    /// A color that resolves to `light` or `dark` based on the active appearance.
    init(light: Color, dark: Color) {
        #if canImport(UIKit)
        self.init(uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark ? UIColor(dark) : UIColor(light)
        })
        #elseif canImport(AppKit)
        self.init(nsColor: NSColor(name: nil) { appearance in
            appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? NSColor(dark) : NSColor(light)
        })
        #else
        self = dark
        #endif
    }
}

/// Background colors for lists. Each list stores one dark-palette hex; in light
/// mode that hue maps (by palette index) to a soft pastel of the same family,
/// so dark text stays readable on every page. Resolve through `color(for:)` —
/// never `Color(hex:)` directly — so the swatch flips with the appearance.
enum ListColor {
    static let defaultHex = "0B0B0C"

    static let palette: [String] = [
        "0B0B0C", // near-black (default)
        "26221F", // warm gray
        "1F2126", // cool gray
        "1B2330", // slate
        "3A1B1E", // red
        "33241A", // umber
        "332B14", // amber
        "2A2D15", // olive
        "1B3120", // green
        "153029", // teal
        "142B33", // cyan
        "182338", // blue
        "221E3D", // indigo
        "2B1A3A", // purple
        "33182E", // magenta
        "391C26", // pink
    ]

    /// Light-mode counterparts, in the same hue order as `palette`.
    static let lightPalette: [String] = [
        "F4F4F2", // near-white (default)
        "F2EEEA", // warm gray
        "ECEEF2", // cool gray
        "E6EBF3", // slate
        "F8E5E6", // red
        "F5EADD", // umber
        "F5EDD7", // amber
        "EEF1DA", // olive
        "DEF1E3", // green
        "DAF1E9", // teal
        "DCF0F5", // cyan
        "E0E8F8", // blue
        "E7E3F8", // indigo
        "EFE3F8", // purple
        "F8E3F2", // magenta
        "F8E3EA", // pink
    ]

    static var defaultLightHex: String { lightPalette[0] }

    static func randomHex() -> String {
        palette.randomElement() ?? defaultHex
    }

    /// The light-mode hex paired with a stored (dark-palette) hex.
    static func lightHex(for hex: String) -> String {
        let normalized = hex.hasPrefix("#") ? String(hex.dropFirst()) : hex
        if let index = palette.firstIndex(where: { $0.caseInsensitiveCompare(normalized) == .orderedSame }) {
            return lightPalette[index]
        }
        return defaultLightHex
    }

    /// Appearance-adaptive background color for a stored list hex.
    static func color(for hex: String) -> Color {
        Color(light: Color(hex: lightHex(for: hex)), dark: Color(hex: hex))
    }
}
