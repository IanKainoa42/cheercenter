//
//  BrandTypography.swift
//  CheerCenter
//
//  Barlow / Barlow Condensed (OFL) — bundled under Resources/Fonts.
//

import SwiftUI

enum BrandTypography {
    static let condensedExtraBold = "BarlowCondensed-ExtraBold"
    static let semiBold = "Barlow-SemiBold"
    static let regular = "Barlow-Regular"

  static func wordmark(size: CGFloat) -> Font {
        .custom(condensedExtraBold, size: size)
    }

    static func headline(size: CGFloat) -> Font {
        .custom(condensedExtraBold, size: size)
    }

    static func body(size: CGFloat, weight: Font.Weight = .regular) -> Font {
        switch weight {
        case .semibold, .bold, .heavy:
            return .custom(semiBold, size: size)
        default:
            return .custom(regular, size: size)
        }
    }

    static func tagline(size: CGFloat) -> Font {
        .custom(regular, size: size)
    }
}