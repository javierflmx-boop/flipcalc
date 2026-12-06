import SwiftUI

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: 1)
    }
}

/// The calm light theme from the website.
enum Theme {
    static let bg = Color(hex: 0xF7F4EE)        // warm off-white page
    static let card = Color.white
    static let ink = Color(hex: 0x1D1A16)       // main text
    static let ink2 = Color(hex: 0x5B544A)      // secondary text
    static let ink3 = Color(hex: 0x8A8276)      // hints
    static let line = Color(hex: 0xE4DED3)
    static let gold = Color(hex: 0x8F6209)      // brand accent
    static let goldSoft = Color(hex: 0xF6E7C2)
    static let good = Color(hex: 0x1F7A3D)
    static let goodBg = Color(hex: 0xE6F4EA)
    static let goodBorder = Color(hex: 0xB7DFC3)
    static let bad = Color(hex: 0xB42318)
    static let badBg = Color(hex: 0xFDECEA)
    static let badBorder = Color(hex: 0xF4C1BB)
    static let dark = Color(hex: 0x2B2116)      // buttons
    static let keyBg = Color(hex: 0xF1ECE3)
    static let selectedCard = Color(hex: 0xFFFCF4)
}

enum Tone {
    case ink, good, bad, gold

    var color: Color {
        switch self {
        case .ink: return Theme.ink
        case .good: return Theme.good
        case .bad: return Theme.bad
        case .gold: return Theme.gold
        }
    }
}

extension View {
    /// White rounded card with a thin border, like the website's boxes.
    func cardStyle(selected: Bool = false, radius: CGFloat = 12) -> some View {
        self
            .background(RoundedRectangle(cornerRadius: radius).fill(Theme.card))
            .overlay(RoundedRectangle(cornerRadius: radius)
                .stroke(selected ? Theme.gold : Theme.line, lineWidth: 1))
            .overlay(RoundedRectangle(cornerRadius: radius + 2)
                .stroke(selected ? Theme.goldSoft : .clear, lineWidth: 2)
                .padding(-2))
    }

    func capsLabel(size: CGFloat = 12) -> some View {
        self
            .font(.system(size: size, weight: .bold))
            .tracking(0.5)
            .textCase(.uppercase)
            .foregroundStyle(Theme.ink2)
    }
}
