//
//  BrandIconPaths.swift
//  CheerCenter
//
//  Shared vector paths for CHEERCENTER brand icons (chamfered, recognizable silhouettes).
//

import SwiftUI

enum BrandIconPaths {
    /// Head (chamfered square) + shoulders block for one person.
    static func person(
        in size: CGFloat,
        center: CGPoint,
        scale: CGFloat,
        stroke: CGFloat,
        chamfer: CGFloat
    ) -> some View {
        let unit = size * scale
        let head = unit * 0.44
        let shoulderW = unit * 1.12
        let shoulderH = unit * 0.38

        return ZStack {
            Circle()
                .stroke(style: StrokeStyle(lineWidth: stroke))
                .frame(width: head, height: head)
                .position(x: center.x, y: center.y - unit * 0.24)
            strokeRect(
                width: shoulderW,
                height: shoulderH,
                chamfer: chamfer * scale,
                stroke: stroke
            )
            .position(x: center.x, y: center.y + unit * 0.22)
        }
        .accessibilityHidden(true)
    }

    static func strokeRect(
        width: CGFloat,
        height: CGFloat,
        chamfer: CGFloat,
        stroke: CGFloat
    ) -> some View {
        ChamferedRectOutline(chamfer: chamfer)
            .stroke(style: StrokeStyle(lineWidth: stroke, lineCap: .square, lineJoin: .miter))
            .frame(width: width, height: height)
    }

    static func filledStroke(_ path: Path, stroke: CGFloat) -> some View {
        path.strokedPath(StrokeStyle(lineWidth: stroke, lineCap: .square, lineJoin: .miter))
    }

    /// Horizontal sliders — recognizable settings control (no crosshair).
    static func sliders(size: CGFloat, stroke: CGFloat, chamfer: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: size * 0.13) {
            ForEach(0..<3, id: \.self) { row in
                ZStack(alignment: .leading) {
                    ChamferedRectOutline(chamfer: chamfer * 0.2)
                        .stroke(style: StrokeStyle(lineWidth: stroke * 0.7))
                        .frame(width: size * 0.78, height: stroke * 0.65)
                    strokeRect(
                        width: size * 0.2,
                        height: size * 0.2,
                        chamfer: chamfer * 0.35,
                        stroke: stroke
                    )
                    .offset(x: size * (0.08 + CGFloat(row) * 0.22))
                }
                .frame(width: size * 0.78)
            }
        }
        .frame(width: size, height: size)
    }

    /// Gear cog — teeth around a ring (not a crosshair).
    static func gear(size: CGFloat, stroke: CGFloat, chamfer: CGFloat) -> some View {
        let outer = size * 0.42
        let inner = size * 0.26
        let toothHeight = outer - inner
        return ZStack {
            ForEach(0..<8, id: \.self) { index in
                ChamferedRectOutline(chamfer: chamfer * 0.35)
                    .stroke(style: StrokeStyle(lineWidth: stroke * 0.85))
                    .frame(width: stroke * 1.1, height: toothHeight)
                    .offset(y: -(inner + toothHeight / 2))
                    .rotationEffect(.degrees(Double(index) * 45))
            }
            Circle()
                .stroke(style: StrokeStyle(lineWidth: stroke))
                .frame(width: inner * 2, height: inner * 2)
            Circle()
                .stroke(style: StrokeStyle(lineWidth: stroke))
                .frame(width: outer * 2, height: outer * 2)
        }
        .frame(width: size, height: size)
    }

    static func pencil(size: CGFloat, stroke: CGFloat, chamfer: CGFloat) -> some View {
        ZStack {
            ChamferedRectOutline(chamfer: chamfer * 0.45)
                .stroke(style: StrokeStyle(lineWidth: stroke, lineJoin: .miter))
                .frame(width: size * 0.28, height: size * 0.66)
                .rotationEffect(.degrees(-40))
                .offset(x: size * 0.04, y: size * 0.02)
            Path { path in
                path.move(to: CGPoint(x: size * 0.7, y: size * 0.18))
                path.addLine(to: CGPoint(x: size * 0.86, y: size * 0.34))
                path.addLine(to: CGPoint(x: size * 0.66, y: size * 0.5))
                path.closeSubpath()
            }
            .strokedPath(StrokeStyle(lineWidth: stroke, lineJoin: .miter))
            strokeRect(
                width: size * 0.22,
                height: size * 0.16,
                chamfer: chamfer * 0.25,
                stroke: stroke
            )
            .offset(x: -size * 0.24, y: size * 0.28)
        }
    }

    static func house(size: CGFloat, stroke: CGFloat, chamfer: CGFloat) -> some View {
        let w = size
        return ZStack {
            Path { path in
                path.move(to: CGPoint(x: w * 0.18, y: w * 0.44))
                path.addLine(to: CGPoint(x: w * 0.5, y: w * 0.16))
                path.addLine(to: CGPoint(x: w * 0.82, y: w * 0.44))
            }
            .strokedPath(StrokeStyle(lineWidth: stroke, lineCap: .square, lineJoin: .miter))
            strokeRect(
                width: w * 0.62,
                height: w * 0.44,
                chamfer: chamfer,
                stroke: stroke
            )
            .offset(y: w * 0.16)
            strokeRect(
                width: w * 0.22,
                height: w * 0.2,
                chamfer: chamfer * 0.4,
                stroke: stroke
            )
            .offset(y: w * 0.24)
        }
    }

    static func stuntPyramid(size: CGFloat, stroke: CGFloat, chamfer: CGFloat) -> some View {
        let cx = size * 0.5
        let baseW = size * 0.24
        let baseH = size * 0.26
        let flyerW = size * 0.22
        let flyerH = size * 0.24
        return ZStack {
            strokeRect(
                width: size * 0.7,
                height: stroke * 0.9,
                chamfer: chamfer * 0.25,
                stroke: stroke
            )
            .offset(y: size * 0.36)
            strokeRect(width: baseW, height: baseH, chamfer: chamfer * 0.35, stroke: stroke)
                .offset(x: -size * 0.2, y: size * 0.18)
            strokeRect(width: baseW, height: baseH, chamfer: chamfer * 0.35, stroke: stroke)
                .offset(x: size * 0.2, y: size * 0.18)
            Circle()
                .stroke(style: StrokeStyle(lineWidth: stroke))
                .frame(width: flyerW, height: flyerW)
                .offset(y: -size * 0.14)
            strokeRect(width: flyerW * 0.9, height: flyerH * 0.55, chamfer: chamfer * 0.3, stroke: stroke)
                .offset(y: -size * 0.02)
            Path { path in
                path.move(to: CGPoint(x: cx - size * 0.12, y: size * 0.08))
                path.addLine(to: CGPoint(x: cx, y: -size * 0.06))
                path.move(to: CGPoint(x: cx + size * 0.12, y: size * 0.08))
                path.addLine(to: CGPoint(x: cx, y: -size * 0.06))
            }
            .strokedPath(StrokeStyle(lineWidth: stroke, lineCap: .square))
        }
    }

    static func trophy(size: CGFloat, stroke: CGFloat, chamfer: CGFloat) -> some View {
        ZStack {
            Path { path in
                let left = size * 0.26
                let right = size * 0.74
                path.move(to: CGPoint(x: left, y: size * 0.34))
                path.addLine(to: CGPoint(x: left, y: size * 0.5))
                path.addQuadCurve(
                    to: CGPoint(x: right, y: size * 0.5),
                    control: CGPoint(x: size * 0.5, y: size * 0.72)
                )
                path.addLine(to: CGPoint(x: right, y: size * 0.34))
                path.closeSubpath()
            }
            .strokedPath(StrokeStyle(lineWidth: stroke, lineJoin: .miter))
            Path { path in
                path.move(to: CGPoint(x: size * 0.18, y: size * 0.4))
                path.addQuadCurve(
                    to: CGPoint(x: size * 0.18, y: size * 0.54),
                    control: CGPoint(x: size * 0.06, y: size * 0.47))
                path.move(to: CGPoint(x: size * 0.82, y: size * 0.4))
                path.addQuadCurve(
                    to: CGPoint(x: size * 0.82, y: size * 0.54),
                    control: CGPoint(x: size * 0.94, y: size * 0.47))
            }
            .strokedPath(StrokeStyle(lineWidth: stroke, lineCap: .square))
            strokeRect(
                width: size * 0.14,
                height: size * 0.16,
                chamfer: chamfer * 0.25,
                stroke: stroke
            )
            .offset(y: size * 0.2)
            strokeRect(
                width: size * 0.4,
                height: size * 0.11,
                chamfer: chamfer * 0.35,
                stroke: stroke
            )
            .offset(y: size * 0.36)
        }
    }

    static func flame(size: CGFloat, stroke: CGFloat) -> some View {
        Path { path in
            path.move(to: CGPoint(x: size * 0.5, y: size * 0.86))
            path.addLine(to: CGPoint(x: size * 0.22, y: size * 0.56))
            path.addLine(to: CGPoint(x: size * 0.36, y: size * 0.14))
            path.addLine(to: CGPoint(x: size * 0.5, y: size * 0.32))
            path.addLine(to: CGPoint(x: size * 0.64, y: size * 0.12))
            path.addLine(to: CGPoint(x: size * 0.78, y: size * 0.54))
            path.closeSubpath()
        }
        .strokedPath(StrokeStyle(lineWidth: stroke, lineCap: .square, lineJoin: .miter))
    }

    static func stopwatch(size: CGFloat, stroke: CGFloat, chamfer: CGFloat) -> some View {
        ZStack {
            Circle()
                .stroke(style: StrokeStyle(lineWidth: stroke))
                .frame(width: size * 0.68, height: size * 0.68)
            strokeRect(width: size * 0.08, height: size * 0.12, chamfer: chamfer * 0.2, stroke: stroke)
                .offset(y: -size * 0.4)
            Path { path in
                path.move(to: CGPoint(x: size * 0.5, y: size * 0.5))
                path.addLine(to: CGPoint(x: size * 0.5, y: size * 0.3))
                path.move(to: CGPoint(x: size * 0.5, y: size * 0.5))
                path.addLine(to: CGPoint(x: size * 0.64, y: size * 0.56))
            }
            .strokedPath(StrokeStyle(lineWidth: stroke, lineCap: .square, lineJoin: .miter))
        }
    }

    static func percentMark(size: CGFloat, stroke: CGFloat) -> some View {
        let dot = size * 0.15
        let slash = stroke * 1.05
        return ZStack {
            Path { path in
                path.move(to: CGPoint(x: size * 0.24, y: size * 0.76))
                path.addLine(to: CGPoint(x: size * 0.76, y: size * 0.24))
            }
            .strokedPath(StrokeStyle(lineWidth: slash, lineCap: .square))
            Circle()
                .stroke(style: StrokeStyle(lineWidth: slash))
                .frame(width: dot * 2, height: dot * 2)
                .position(x: size * 0.3, y: size * 0.3)
            Circle()
                .stroke(style: StrokeStyle(lineWidth: slash))
                .frame(width: dot * 2, height: dot * 2)
                .position(x: size * 0.7, y: size * 0.7)
        }
    }

    static func star(size: CGFloat, stroke: CGFloat) -> some View {
        Path { path in
            let cx = size * 0.5
            let cy = size * 0.5
            let outer = size * 0.34
            let inner = size * 0.14
            for i in 0..<8 {
                let angle = Double(i) * .pi / 4 - .pi / 2
                let radius = i.isMultiple(of: 2) ? outer : inner
                let point = CGPoint(
                    x: cx + CGFloat(cos(angle)) * radius,
                    y: cy + CGFloat(sin(angle)) * radius
                )
                if i == 0 { path.move(to: point) } else { path.addLine(to: point) }
            }
            path.closeSubpath()
        }
        .strokedPath(StrokeStyle(lineWidth: stroke, lineJoin: .miter))
    }

    static func clock(size: CGFloat, stroke: CGFloat) -> some View {
        ZStack {
            Circle()
                .stroke(style: StrokeStyle(lineWidth: stroke))
                .frame(width: size * 0.7, height: size * 0.7)
            Path { path in
                path.move(to: CGPoint(x: size * 0.5, y: size * 0.5))
                path.addLine(to: CGPoint(x: size * 0.5, y: size * 0.26))
                path.move(to: CGPoint(x: size * 0.5, y: size * 0.5))
                path.addLine(to: CGPoint(x: size * 0.68, y: size * 0.58))
            }
            .strokedPath(StrokeStyle(lineWidth: stroke, lineCap: .square, lineJoin: .miter))
        }
    }

    static func warningTriangle(size: CGFloat, stroke: CGFloat) -> some View {
        ZStack {
            Path { path in
                path.move(to: CGPoint(x: size * 0.5, y: size * 0.12))
                path.addLine(to: CGPoint(x: size * 0.88, y: size * 0.84))
                path.addLine(to: CGPoint(x: size * 0.12, y: size * 0.84))
                path.closeSubpath()
            }
            .strokedPath(StrokeStyle(lineWidth: stroke, lineJoin: .miter))
            Rectangle()
                .frame(width: stroke * 0.9, height: size * 0.22)
                .offset(y: -size * 0.06)
            Circle()
                .frame(width: stroke * 1.1, height: stroke * 1.1)
                .offset(y: size * 0.14)
        }
    }

    static func scoresheetGrid(size: CGFloat, stroke: CGFloat, chamfer: CGFloat) -> some View {
        ZStack {
            strokeRect(width: size * 0.76, height: size * 0.82, chamfer: chamfer, stroke: stroke)
            Path { path in
                let left = size * 0.14
                let right = size * 0.86
                let top = size * 0.22
                let bottom = size * 0.86
                path.move(to: CGPoint(x: size * 0.42, y: top))
                path.addLine(to: CGPoint(x: size * 0.42, y: bottom))
                path.move(to: CGPoint(x: left, y: size * 0.46))
                path.addLine(to: CGPoint(x: right, y: size * 0.46))
                path.move(to: CGPoint(x: left, y: size * 0.66))
                path.addLine(to: CGPoint(x: right, y: size * 0.66))
            }
            .strokedPath(StrokeStyle(lineWidth: stroke * 0.85, lineCap: .square))
        }
    }

    static func routineFlow(size: CGFloat, stroke: CGFloat, chamfer: CGFloat) -> some View {
        let box = size * 0.22
        let gap = size * 0.08
        return ZStack {
            HStack(spacing: gap) {
                strokeRect(width: box, height: box, chamfer: chamfer * 0.5, stroke: stroke)
                strokeRect(width: box, height: box, chamfer: chamfer * 0.5, stroke: stroke)
                strokeRect(width: box, height: box, chamfer: chamfer * 0.5, stroke: stroke)
            }
            Path { path in
                path.move(to: CGPoint(x: size * 0.34, y: size * 0.5))
                path.addLine(to: CGPoint(x: size * 0.42, y: size * 0.5))
                path.move(to: CGPoint(x: size * 0.58, y: size * 0.5))
                path.addLine(to: CGPoint(x: size * 0.66, y: size * 0.5))
            }
            .strokedPath(StrokeStyle(lineWidth: stroke, lineCap: .square))
        }
    }

    static func runThroughSheet(size: CGFloat, stroke: CGFloat, chamfer: CGFloat) -> some View {
        ZStack {
            strokeRect(width: size * 0.68, height: size * 0.8, chamfer: chamfer, stroke: stroke)
                .offset(x: -size * 0.04)
            Path { path in
                path.move(to: CGPoint(x: size * 0.38, y: size * 0.5))
                path.addLine(to: CGPoint(x: size * 0.72, y: size * 0.5))
                path.move(to: CGPoint(x: size * 0.64, y: size * 0.42))
                path.addLine(to: CGPoint(x: size * 0.72, y: size * 0.5))
                path.addLine(to: CGPoint(x: size * 0.64, y: size * 0.58))
            }
            .strokedPath(StrokeStyle(lineWidth: stroke, lineCap: .square, lineJoin: .miter))
        }
    }

    static func documentFolded(size: CGFloat, stroke: CGFloat, chamfer: CGFloat) -> some View {
        ZStack {
            strokeRect(width: size * 0.68, height: size * 0.82, chamfer: chamfer, stroke: stroke)
            Path { path in
                path.move(to: CGPoint(x: size * 0.58, y: size * 0.12))
                path.addLine(to: CGPoint(x: size * 0.74, y: size * 0.28))
                path.addLine(to: CGPoint(x: size * 0.58, y: size * 0.28))
                path.closeSubpath()
            }
            .strokedPath(StrokeStyle(lineWidth: stroke * 0.85, lineJoin: .miter))
            VStack(spacing: size * 0.08) {
                ForEach(0..<3, id: \.self) { _ in
                    Rectangle()
                        .frame(width: size * 0.36, height: stroke * 0.75)
                }
            }
            .offset(y: size * 0.12)
        }
    }
}