//
//  BrandIconContactSheet.swift
//  CheerCenter
//

import SwiftUI
import UIKit

enum BrandIconContactSheet {
    @MainActor
    static func renderCatalogImage(scale: CGFloat = 3) -> UIImage? {
        let view = BrandIconCatalogExportView()
        let renderer = ImageRenderer(content: view)
        renderer.scale = scale
        return renderer.uiImage
    }
}