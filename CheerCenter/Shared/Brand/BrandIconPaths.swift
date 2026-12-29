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
        let head = unit * 0.4
        let shoulderW = unit * 1.05
        let shoulderH = unit * 0.36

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
        VStack(alignment: .leading, spacing: size * 0.14) {
            ForEach(0..<3, id: \.self) { row in
                ZStack(alignment: .leading) {
                    Rectangle()
                        .frame(width: size * 0.72, height: stroke * 0.75)
                    strokeRect(
                        width: size * 0.16,
                        height: size * 0.16,
                        chamfer: chamfer * 0.35,
                        stroke: stroke
                    )
                    .offset(x: size * (0.12 + CGFloat(row) * 0.18))
                }
                .frame(width: size * 0.72)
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
            ChamferedRectOutline(chamfer: chamfer * 0.5)
                .stroke(style: StrokeStyle(lineWidth: stroke, lineJoin: .miter))
                .frame(width: size * 0.22, height: size * 0.62)
                .rotationEffect(.degrees(-42))
                .offset(x: size * 0.06, y: size * 0.04)
            Path { path in
                path.move(to: CGPoint(x: size * 0.72, y: size * 0.2))
                path.addLine(to: CGPoint(x: size * 0.84, y: size * 0.32))
                path.addLine(to: CGPoint(x: size * 0.68, y: size * 0.48))
                path.closeSubpath()
            }
            .strokedPath(StrokeStyle(lineWidth: stroke, lineJoin: .miter))
            strokeRect(
                width: size * 0.18,
                height: size * 0.14,
                chamfer: chamfer * 0.3,
                stroke: stroke
            )
            .offset(x: -size * 0.22, y: size * 0.26)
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
        return ZStack {
            person(
                in: size,
                center: CGPoint(x: size * 0.34, y: size * 0.62),
                scale: 0.36,
                stroke: stroke,
                chamfer: chamfer
            )
            person(
                in: size,
                center: CGPoint(x: size * 0.66, y: size * 0.62),
                scale: 0.36,
                stroke: stroke,
                chamfer: chamfer
            )
            person(
                in: size,
                center: CGPoint(x: cx, y: size * 0.34),
                scale: 0.42,
                stroke: stroke,
                chamfer: chamfer
            )
            Path { path in
                path.move(to: CGPoint(x: size * 0.36, y: size * 0.5))
                path.addLine(to: CGPoint(x: cx, y: size * 0.38))
                path.move(to: CGPoint(x: size * 0.64, y: size * 0.5))
                path.addLine(to: CGPoint(x: cx, y: size * 0.38))
            }
            .strokedPath(StrokeStyle(lineWidth: stroke, lineCap: .square))
        }
    }

    static func trophy(size: CGFloat, stroke: CGFloat, chamfer: CGFloat) -> some View {
        ZStack {
            Path { path in
                let left = size * 0.28
                let right = size * 0.72
                path.move(to: CGPoint(x: left, y: size * 0.38))
                path.addLine(to: CGPoint(x: left, y: size * 0.52))
                path.addQuadCurve(
                    to: CGPoint(x: right, y: size * 0.52),
                    control: CGPoint(x: size * 0.5, y: size * 0.7)
                )
                path.addLine(to: CGPoint(x: right, y: size * 0.38))
                path.addLine(to: CGPoint(x: left, y: size * 0.38))
            }
            .strokedPath(StrokeStyle(lineWidth: stroke, lineJoin: .miter))
            Path { path in
                path.move(to: CGPoint(x: size * 0.22, y: size * 0.42))
                path.addQuadCurve(
                    to: CGPoint(x: size * 0.22, y: size * 0.56),
                    control: CGPoint(x: size * 0.1, y: size * 0.5)
                )
                path.move(to: CGPoint(x: size * 0.78, y: size * 0.42))
                path.addQuadCurve(
                    to: CGPoint(x: size * 0.78, y: size * 0.56),
                    control: CGPoint(x: size * 0.9, y: size * 0.5)
                )
            }
            .strokedPath(StrokeStyle(lineWidth: stroke, lineCap: .square))
            Rectangle()
                .frame(width: size * 0.12, height: size * 0.14)
                .offset(y: size * 0.22)
            strokeRect(
                width: size * 0.36,
                height: size * 0.1,
                chamfer: chamfer * 0.4,
                stroke: stroke
            )
            .offset(y: size * 0.34)
        }
    }

    static func flame(size: CGFloat, stroke: CGFloat) -> some View {
        ZStack {
            Path { path in
                path.move(to: CGPoint(x: size * 0.5, y: size * 0.1))
                path.addCurve(
                    to: CGPoint(x: size * 0.5, y: size * 0.88),
                    control1: CGPoint(x: size * 0.78, y: size * 0.32),
                    control2: CGPoint(x: size * 0.72, y: size * 0.72)
                )
                path.addCurve(
                    to: CGPoint(x: size * 0.5, y: size * 0.1),
                    control1: CGPoint(x: size * 0.28, y: size * 0.72),
                    control2: CGPoint(x: size * 0.22, y: size * 0.32)
                )
            }
            .strokedPath(StrokeStyle(lineWidth: stroke, lineJoin: .round))
            Path { path in
                path.move(to: CGPoint(x: size * 0.5, y: size * 0.36))
                path.addCurve(
                    to: CGPoint(x: size * 0.5, y: size * 0.72),
                    control1: CGPoint(x: size * 0.62, y: size * 0.46),
                    control2: CGPoint(x: size * 0.6, y: size * 0.64)
                )
                path.addCurve(
                    to: CGPoint(x: size * 0.5, y: size * 0.36),
                    control1: CGPoint(x: size * 0.4, y: size * 0.64),
                    control2: CGPoint(x: size * 0.38, y: size * 0.46)
                )
            }
            .strokedPath(StrokeStyle(lineWidth: stroke * 0.85, lineJoin: .round))
        }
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
        let dot = size * 0.11
        return ZStack {
            Path { path in
                path.move(to: CGPoint(x: size * 0.28, y: size * 0.72))
                path.addLine(to: CGPoint(x: size * 0.72, y: size * 0.28))
            }
            .strokedPath(StrokeStyle(lineWidth: stroke, lineCap: .square))
            Circle()
                .stroke(style: StrokeStyle(lineWidth: stroke))
                .frame(width: dot * 2, height: dot * 2)
                .position(x: size * 0.32, y: size * 0.32)
            Circle()
                .stroke(style: StrokeStyle(lineWidth: stroke))
                .frame(width: dot * 2, height: dot * 2)
                .position(x: size * 0.68, y: size * 0.68)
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