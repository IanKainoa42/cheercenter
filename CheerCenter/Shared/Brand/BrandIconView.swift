//
//  BrandIconView.swift
//  CheerCenter
//

import SwiftUI

struct BrandIconView: View {
    let icon: BrandIcon
    var size: CGFloat = 22
    var tint: Color = BrandIconColor.token

    var body: some View {
        Image(icon.assetName)
            .renderingMode(.template)
            .resizable()
            .scaledToFit()
            .frame(width: size, height: size)
            .foregroundStyle(tint)
            .accessibilityLabel(icon.accessibilityLabel)
    }
}

struct BrandIconLabel: View {
    let title: String
    let icon: BrandIcon
    var iconSize: CGFloat = 20

    var body: some View {
        Label {
            Text(title)
        } icon: {
            BrandIconView(icon: icon, size: iconSize)
        }
    }
}

struct BrandIconCatalogView: View {
  private let columns = [GridItem(.adaptive(minimum: 88), spacing: 16)]

  var body: some View {
    ScrollView {
      Self.brandIconCatalogGrid
    }
    .background(BrandTheme.ColorToken.paper)
    .navigationTitle("Brand Icons")
  }
}

struct BrandIconCatalogExportView: View {
  private let columns = [GridItem(.adaptive(minimum: 88), spacing: 16)]

  var body: some View {
    VStack(alignment: .leading, spacing: 16) {
      Text("CHEERCENTER brand icons")
        .font(BrandTypography.headline(size: 20))
        .foregroundStyle(BrandTheme.ColorToken.ink)
      BrandIconCatalogView.brandIconCatalogGrid
    }
    .padding(20)
    .frame(width: 390)
    .background(BrandTheme.ColorToken.paper)
  }
}

extension BrandIconCatalogView {
  fileprivate static var brandIconCatalogGrid: some View {
    let columns = [GridItem(.adaptive(minimum: 88), spacing: 16)]
    return LazyVGrid(columns: columns, spacing: 20) {
      ForEach(BrandIcon.allCases) { icon in
        VStack(spacing: 8) {
          BrandIconView(icon: icon, size: 36)
          Text(icon.rawValue)
            .font(.caption2)
            .multilineTextAlignment(.center)
            .foregroundStyle(BrandTheme.ColorToken.ink)
        }
        .frame(maxWidth: .infinity)
        .padding(8)
        .background(AppConfiguration.Colors.cardBackground)
        .cornerRadius(8)
      }
    }
  }
}