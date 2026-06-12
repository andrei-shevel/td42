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
