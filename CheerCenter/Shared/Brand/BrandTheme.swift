//
//  BrandTheme.swift
//  CheerCenter
//
//  Locked CHEERCENTER brand color tokens (see Resources/Brand/BRAND.md).
//

import SwiftUI

/// Central brand color and copy tokens for the CHEERCENTER visual system.
enum BrandTheme {
    static let tagline = "EVERY POINT YOU LOST, INSTANTLY"

    enum ColorToken {
        static let paper = color(hex: 0xF4F2EE)
        static let ink = color(hex: 0x1A1D21)
        static let graphite = color(hex: 0x1C1F22)
        static let mute = color(hex: 0x6B7178)
        static let muteOnGraphite = color(hex: 0x9AA0A6)
        static let deepCrimson = color(hex: 0x9E1B32)

        /// Functional status colors — never use as the brand accent.
        static let success = color(hex: 0x23825C)
        static let gold = color(hex: 0xD4A13B)
        static let rust = color(hex: 0xA85A48)

        private static func color(hex: UInt32, alpha: Double = 1) -> Color {
            let red = Double((hex >> 16) & 0xFF) / 255.0
            let green = Double((hex >> 8) & 0xFF) / 255.0
            let blue = Double(hex & 0xFF) / 255.0
            return Color(red: red, green: green, blue: blue, opacity: alpha)
        }
    }
}

extension Color {
    /// Builds a color from a 24-bit RGB hex value (e.g. `0x9E1B32`).
    init(brandHex hex: UInt32, opacity: Double = 1) {
        let red = Double((hex >> 16) & 0xFF) / 255.0
        let green = Double((hex >> 8) & 0xFF) / 255.0
        let blue = Double(hex & 0xFF) / 255.0
        self.init(red: red, green: green, blue: blue, opacity: opacity)
    }
}