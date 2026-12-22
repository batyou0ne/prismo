import SwiftUI
import PrismoEngine

/// Dusk glass palette.
enum Palette {
    static let backgroundTop = Color(hex: 0x1B1033)
    static let backgroundBottom = Color(hex: 0x0B0F2A)
    static let boardFill = Color.white.opacity(0.06)
    static let boardStroke = Color.white.opacity(0.14)
    static let cellLine = Color.white.opacity(0.07)
    static let textPrimary = Color.white
    static let textSecondary = Color.white.opacity(0.62)
    static let accent = Color(hex: 0xFFC857)
    static let meterStart = Color(hex: 0x4CC9F0)
    static let meterEnd = Color(hex: 0x9B5DE5)
    static let danger = Color(hex: 0xFF6B6B)

    static let prismGradient = LinearGradient(
        colors: [Color(hex: 0xFF6B6B), Color(hex: 0xFFC857), Color(hex: 0x3DDC97), Color(hex: 0x4CC9F0), Color(hex: 0x9B5DE5)],
        startPoint: .leading, endPoint: .trailing
    )

    static func color(for gem: PieceColor) -> Color {
        switch gem {
        case .coral:  Color(hex: 0xFF6B6B)
        case .amber:  Color(hex: 0xFFC857)
        case .mint:   Color(hex: 0x3DDC97)
        case .sky:    Color(hex: 0x4CC9F0)
        case .violet: Color(hex: 0x9B5DE5)
        }
    }

    /// Lighter tint for the top of a gem's gradient.
    static func highlight(for gem: PieceColor) -> Color {
        color(for: gem).blended(with: .white, amount: 0.35)
    }

    /// Darker tone for the bottom of a gem's gradient.
    static func shade(for gem: PieceColor) -> Color {
        color(for: gem).blended(with: Color(hex: 0x120A2A), amount: 0.35)
    }
}

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }

    /// Linear blend in sRGB. (SwiftUI has `mix(with:by:)` only from iOS 18.)
    func blended(with other: Color, amount: Double) -> Color {
        let a = UIColor(self), b = UIColor(other)
        var (r1, g1, b1, a1): (CGFloat, CGFloat, CGFloat, CGFloat) = (0, 0, 0, 0)
        var (r2, g2, b2, a2): (CGFloat, CGFloat, CGFloat, CGFloat) = (0, 0, 0, 0)
        a.getRed(&r1, green: &g1, blue: &b1, alpha: &a1)
        b.getRed(&r2, green: &g2, blue: &b2, alpha: &a2)
        let t = CGFloat(amount)
        return Color(.sRGB,
                     red: Double(r1 + (r2 - r1) * t),
                     green: Double(g1 + (g2 - g1) * t),
                     blue: Double(b1 + (b2 - b1) * t),
                     opacity: Double(a1 + (a2 - a1) * t))
    }
}
