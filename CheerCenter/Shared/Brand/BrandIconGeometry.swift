//
//  BrandIconGeometry.swift
//  CheerCenter
//

import SwiftUI

enum BrandIconMetrics {
    static let strokeRatio: CGFloat = 0.11
    static let chamferRatio: CGFloat = 0.09
    static let latchGapRatio: CGFloat = 0.06
}

struct ChamferedRectOutline: Shape {
    var chamfer: CGFloat

    func path(in rect: CGRect) -> Path {
        let c = min(chamfer, rect.width * 0.35, rect.height * 0.35)
        var path = Path()
        path.move(to: CGPoint(x: rect.minX + c, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX - c, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + c))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - c))
        path.addLine(to: CGPoint(x: rect.maxX - c, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX + c, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY - c))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY + c))
        path.closeSubpath()
        return path
    }
}

struct BrandStroke {
    static func width(for size: CGFloat) -> CGFloat {
        let smallBoost: CGFloat = size <= 26 ? 1.22 : (size <= 34 ? 1.1 : 1)
        return max(1.35, size * BrandIconMetrics.strokeRatio * smallBoost)
    }
}