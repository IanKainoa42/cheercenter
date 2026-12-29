//
//  BrandSystemImage.swift
//  CheerCenter
//
//  SF Symbols with the shared brand icon ink tint (selection/status chrome may opt out).
//

import SwiftUI

struct BrandSystemImage: View {
    let name: String
    var size: CGFloat = 20
    var weight: Font.Weight = .regular

    var body: some View {
        Image(systemName: name)
            .font(.system(size: size, weight: weight))
            .symbolRenderingMode(.monochrome)
            .foregroundStyle(BrandIconColor.token)
    }
}

struct BrandSystemLabel: View {
    let title: String
    let systemName: String
    var iconSize: CGFloat = 18

    var body: some View {
        Label {
            Text(title)
        } icon: {
            if let mapped = BrandIcon.legacyOrNil(systemName: systemName) {
                BrandIconView(icon: mapped, size: iconSize)
            } else {
                BrandSystemImage(name: systemName, size: iconSize)
            }
        }
    }
}