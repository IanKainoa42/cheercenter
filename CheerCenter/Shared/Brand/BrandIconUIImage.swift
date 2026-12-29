//
//  BrandIconUIImage.swift
//  CheerCenter
//

import SwiftUI
import UIKit

enum BrandIconUIImage {
    private static var cache: [String: UIImage] = [:]

    @MainActor
    static func make(_ icon: BrandIcon, pointSize: CGFloat) -> UIImage {
        let scale = UITraitCollection.current.displayScale
        let key = "\(icon.rawValue)-\(pointSize)-\(scale)"
        if let cached = cache[key] {
            return cached
        }

        let content = BrandIconView(icon: icon, size: pointSize, tint: .black)
            .frame(width: pointSize, height: pointSize)

        let renderer = ImageRenderer(content: content)
        renderer.scale = scale
        renderer.isOpaque = false

        guard let uiImage = renderer.uiImage else {
            return UIImage()
        }
        let template = uiImage.withRenderingMode(.alwaysTemplate)
        cache[key] = template
        return template
    }
}