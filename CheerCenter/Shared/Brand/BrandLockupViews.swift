//
//  BrandLockupViews.swift
//  CheerCenter
//
//  Wordmark, mark, and lockup compositions for launch, onboarding, and empty states.
//

import SwiftUI

/// Horizontal CHEER + CENTER wordmark (no mark).
struct BrandWordmarkView: View {
    var size: CGFloat = 26

    var body: some View {
        HStack(spacing: 0) {
            Text("CHEER")
                .foregroundColor(BrandTheme.ColorToken.ink)
            Text("CENTER")
                .foregroundColor(BrandTheme.ColorToken.deepCrimson)
        }
        .font(BrandTypography.wordmark(size: size))
        .accessibilityLabel("CheerCenter")
    }
}

/// Brand mark only (rasterized from locked SVG in the asset catalog).
struct BrandMarkView: View {
    var height: CGFloat = 56

    var body: some View {
        Image("BrandMark")
            .resizable()
            .scaledToFit()
            .frame(height: height)
            .accessibilityLabel("CheerCenter mark")
    }
}

/// Tracked-cap tagline for lockups and marketing surfaces inside the app.
struct BrandTaglineView: View {
    var size: CGFloat = 11

    var body: some View {
        Text(BrandTheme.tagline)
            .font(BrandTypography.tagline(size: size))
            .kerning(1.4)
            .textCase(.uppercase)
            .foregroundColor(BrandTheme.ColorToken.mute)
            .multilineTextAlignment(.center)
            .accessibilityLabel("Every point you lost, instantly.")
    }
}

enum BrandLockupStyle {
    case compact
    case horizontal
    case raster
}

/// Composes mark + wordmark, or the full raster lockup when space allows.
struct BrandLockupView: View {
    var style: BrandLockupStyle = .horizontal
    var markHeight: CGFloat = 48
    var wordmarkSize: CGFloat = 22
    var showsTagline: Bool = false

    var body: some View {
        switch style {
        case .raster:
            Image("BrandLockup")
                .resizable()
                .scaledToFit()
                .frame(maxWidth: 320)
                .accessibilityLabel("CheerCenter")
        case .compact, .horizontal:
            VStack(spacing: AppConfiguration.UI.smallPadding) {
                HStack(spacing: AppConfiguration.UI.mediumPadding) {
                    BrandMarkView(height: markHeight)
                    BrandWordmarkView(size: wordmarkSize)
                }
                if showsTagline {
                    BrandTaglineView()
                }
            }
        }
    }
}