//
//  BrandIconUIImage.swift
//  CheerCenter
//

import SwiftUI
import UIKit

enum BrandIconUIImage {
    /// Bump when asset art changes so tab bar bitmaps regenerate.
    private static let cacheRevision = 5
    private static var cache: [String: UIImage] = [:]

    @MainActor
    static func make(_ icon: BrandIcon, pointSize: CGFloat) -> UIImage {
        let scale = UITraitCollection.current.displayScale
        let key = "r\(cacheRevision)-\(icon.rawValue)-\(pointSize)-\(scale)"
        if let cached = cache[key] {
            return cached
        }

        guard let source = UIImage(named: icon.assetName) else {
            return UIImage()
        }

        let targetSize = CGSize(width: pointSize, height: pointSize)
        let format = UIGraphicsImageRendererFormat()
        format.scale = scale
        format.opaque = false

        let renderer = UIGraphicsImageRenderer(size: targetSize, format: format)
        let rendered = renderer.image { _ in
            source.draw(in: CGRect(origin: .zero, size: targetSize))
        }
        let template = rendered.withRenderingMode(.alwaysTemplate)
        cache[key] = template
        return template
    }
}