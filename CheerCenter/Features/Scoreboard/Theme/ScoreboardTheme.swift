//
//  ScoreboardTheme.swift
//  CheerCenter
//

import CheerRulesKit
import SwiftUI

/// CheerCenter brand visual language: warm cream paper backdrop with subtle
/// diagonal hairline texture, crisp white cards, ink typography, bundled
/// Barlow Condensed scoreboard numerals, and deep crimson/maroon accent.
enum ScoreboardTheme {
    // Surfaces — CheerCenter cream & white paper register
    static let appBG = BrandTheme.ColorToken.paper            // #F4F2EE
    static let appBGTop = Color(hex: 0xF8F6F2)
    static let appBGBottom = Color(hex: 0xECE8DF)
    static let well = Color.white                             // crisp white cards
    static let surface2 = Color(hex: 0xEFECE5)                // warm cream pills/controls
    static let separator = Color(hex: 0xDFDAD0)               // warm paper hairline
    static let fill = Color(hex: 0xE6E1D7)                    // progress bar track

    // Ink
    static let label = BrandTheme.ColorToken.ink              // #1A1D21
    static let label2 = BrandTheme.ColorToken.mute            // #6B7178
    static let label3 = Color(hex: 0x8A8F96)

    // Signals — Deep Crimson / Maroon brand accent + functional status tones
    static let accent = BrandTheme.ColorToken.deepCrimson     // #9E1B32
    static let accentText = Color.white
    static let hit = BrandTheme.ColorToken.success            // #23825C
    static let amber = Color(hex: 0xB37D19)                   // high-contrast varsity gold
    static let coral = BrandTheme.ColorToken.deepCrimson      // #9E1B32
    static let blue = Color(hex: 0x2B5B8C)                    // varsity navy
    static let purple = Color(hex: 0x6B4C8C)

    static func tierColor(_ tier: SkillTier) -> Color {
        switch tier {
        case .elite: return accent
        case .advanced: return blue
        case .level: return label2
        }
    }

    static func categoryColor(_ category: ScoreboardCategory) -> Color {
        switch category {
        case .stunts: return BrandTheme.ColorToken.deepCrimson
        case .pyramid: return Color(hex: 0xB37D19)
        case .tosses: return BrandTheme.ColorToken.rust
        case .standingTumbling: return BrandTheme.ColorToken.success
        case .runningTumbling: return Color(hex: 0x2B5B8C)
        case .jumps: return Color(hex: 0x6B4C8C)
        }
    }

    static func categoryIcon(_ category: ScoreboardCategory) -> String {
        switch category {
        case .stunts: return "person.3.fill"
        case .pyramid: return "triangle.fill"
        case .tosses: return "arrow.up.circle.fill"
        case .standingTumbling: return "figure.gymnastics"
        case .runningTumbling: return "figure.run"
        case .jumps: return "figure.jumprope"
        }
    }

    static func scoreColor(percentage: Double, hasSkills: Bool) -> Color {
        guard hasSkills else { return label3 }
        if percentage >= 92 { return hit }
        if percentage >= 75 { return accent }
        return BrandTheme.ColorToken.rust
    }

    static func numeral(_ size: CGFloat, weight: Font.Weight = .heavy) -> Font {
        Font.custom(BrandTypography.condensedExtraBold, size: size).monospacedDigit()
    }

    static func kicker(_ text: String) -> some View {
        Text(text.uppercased())
            .font(.system(size: 10, weight: .bold))
            .tracking(1.6)
            .foregroundStyle(label2)
    }
}

/// Warm cream paper backdrop with subtle diagonal hairline texture.
struct ScoreboardBackdrop: View {
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [ScoreboardTheme.appBGTop, ScoreboardTheme.appBG, ScoreboardTheme.appBGBottom],
                startPoint: .top,
                endPoint: .bottom
            )
            Canvas { context, size in
                let step: CGFloat = 14
                var path = Path()
                var x: CGFloat = -size.height
                while x < size.width + size.height {
                    path.move(to: CGPoint(x: x, y: 0))
                    path.addLine(to: CGPoint(x: x + size.height, y: size.height))
                    x += step
                }
                context.stroke(
                    path,
                    with: .color(BrandTheme.ColorToken.ink.opacity(0.032)),
                    lineWidth: 1
                )
            }
            .allowsHitTesting(false)
        }
    }
}

private struct WellCardModifier: ViewModifier {
    var cornerRadius: CGFloat = 16

    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(ScoreboardTheme.well)
                    .overlay(
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .strokeBorder(ScoreboardTheme.separator, lineWidth: 1)
                    )
                    .shadow(color: BrandTheme.ColorToken.ink.opacity(0.05), radius: 6, x: 0, y: 2)
            )
    }
}

extension View {
    func wellCard(cornerRadius: CGFloat = 16) -> some View {
        modifier(WellCardModifier(cornerRadius: cornerRadius))
    }
}

private extension Color {
    init(hex: UInt32, opacity: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: opacity)
    }
}
