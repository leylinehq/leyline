// SPDX-License-Identifier: GPL-3.0-or-later
// Leyline brand colours (brand/design-system/project/tokens.json). The app otherwise uses the
// system's own fonts, materials and controls, as the brand book's SF fallbacks allow.
import SwiftUI

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xff) / 255,
                  green: Double((hex >> 8) & 0xff) / 255,
                  blue: Double(hex & 0xff) / 255)
    }
}

enum Ley {
    static let ember = Color(hex: 0xFF7A2E)     // primary action
    static let rune = Color(hex: 0xE5267A)      // gradients and marks only, never text
    static let spark = Color(hex: 0xFFB547)     // "it runs"
    static let onEmber = Color(hex: 0x17151A)   // text on ember: never white
    static let inkMuted = Color(hex: 0xA39DAA)
    static let flawless = Color(hex: 0x3FD0D4)
    static let broken = Color(hex: 0xFF5A5F)
}

extension Rating {
    var glyph: String {
        switch self {
        case .flawless: return "◆"
        case .playable: return "◈"
        case .tweaks: return "◇"
        case .broken: return "✕"
        case .untested: return "·"
        }
    }
    var word: String {
        switch self {
        case .flawless: return "Flawless"
        case .playable: return "Playable"
        case .tweaks: return "Needs tweaks"
        case .broken: return "Broken"
        case .untested: return "Untested"
        }
    }
    var color: Color {
        switch self {
        case .flawless: return Ley.flawless
        case .playable: return Ley.spark
        case .tweaks: return Ley.ember
        case .broken: return Ley.broken
        case .untested: return Ley.inkMuted
        }
    }
}
