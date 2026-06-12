import SwiftUI

/// Palette lifted from the prototype: near-black background, warm off-whites,
/// everything else as white at varying opacity.
enum Theme {
    static let background = Color(red: 0x0B / 255, green: 0x0B / 255, blue: 0x0C / 255) // #0B0B0C
    static let ink = Color(red: 0xF4 / 255, green: 0xF4 / 255, blue: 0xF2 / 255)        // #F4F4F2
    static let text = Color(red: 0xED / 255, green: 0xED / 255, blue: 0xEB / 255)        // #EDEDEB
    static let textDimmed = Color.white.opacity(0.3)
    static let hairline = Color.white.opacity(0.09)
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
}

/// Background colors for lists: a fixed palette of dark hue tints (default
/// near-black first) so the white-on-dark design keeps working on every page.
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

    static func randomHex() -> String {
        palette.randomElement() ?? defaultHex
    }
}
