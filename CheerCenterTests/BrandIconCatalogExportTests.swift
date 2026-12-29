//
//  BrandIconCatalogExportTests.swift
//  CheerCenterTests
//

import XCTest
@testable import CheerCenter

final class BrandIconCatalogExportTests: XCTestCase {
    @MainActor
    func test_exportCatalogWhenRequested() throws {
        let artifactsDirectory = URL(fileURLWithPath: "/opt/cursor/artifacts")
        guard FileManager.default.fileExists(atPath: artifactsDirectory.path) else {
            return
        }

        let output = artifactsDirectory.appendingPathComponent("cheercenter-brand-icon-contact-sheet.png")
        try FileManager.default.createDirectory(
            at: output.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )

        guard let image = BrandIconContactSheet.renderCatalogImage() else {
            XCTFail("Failed to render brand icon catalog")
            return
        }

        guard let data = image.pngData() else {
            XCTFail("Failed to encode PNG")
            return
        }

        try data.write(to: output, options: .atomic)
    }
}