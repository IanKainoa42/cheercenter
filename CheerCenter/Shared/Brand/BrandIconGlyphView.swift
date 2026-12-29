//
//  BrandIconGlyphView.swift
//  CheerCenter
//

import SwiftUI

struct BrandIconGlyphView: View {
    let kind: BrandIcon

    var body: some View {
        GeometryReader { geometry in
            let size = min(geometry.size.width, geometry.size.height)
            let stroke = BrandStroke.width(for: size)
            let chamfer = size * BrandIconMetrics.chamferRatio
            glyphContent(size: size, stroke: stroke, chamfer: chamfer)
                .frame(width: geometry.size.width, height: geometry.size.height)
        }
        .aspectRatio(1, contentMode: .fit)
    }

    @ViewBuilder
    private func glyphContent(size: CGFloat, stroke: CGFloat, chamfer: CGFloat) -> some View {
        switch kind {
        case .overview:
            BrandIconPaths.house(size: size, stroke: stroke, chamfer: chamfer)
        case .athletes, .roster, .emptyTeam:
            athletesGroup(size: size, stroke: stroke, chamfer: chamfer)
        case .stuntGroups:
            BrandIconPaths.stuntPyramid(size: size, stroke: stroke, chamfer: chamfer)
        case .routine:
            BrandIconPaths.routineFlow(size: size, stroke: stroke, chamfer: chamfer)
        case .scoresheet:
            BrandIconPaths.scoresheetGrid(size: size, stroke: stroke, chamfer: chamfer)
        case .practice:
            BrandIconPaths.stopwatch(size: size, stroke: stroke, chamfer: chamfer)
        case .competition:
            BrandIconPaths.trophy(size: size, stroke: stroke, chamfer: chamfer)
        case .more:
            moreGlyph(size: size, stroke: stroke, chamfer: chamfer)
        case .runThrough:
            BrandIconPaths.runThroughSheet(size: size, stroke: stroke, chamfer: chamfer)
        case .edit:
            BrandIconPaths.pencil(size: size, stroke: stroke, chamfer: chamfer)
        case .play:
            playGlyph(size: size, stroke: stroke)
        case .addAthlete:
            addAthleteGlyph(size: size, stroke: stroke, chamfer: chamfer)
        case .difficulty:
            difficultyGlyph(size: size, stroke: stroke, chamfer: chamfer)
        case .settings:
            BrandIconPaths.sliders(size: size, stroke: stroke, chamfer: chamfer)
        case .hitStreak:
            BrandIconPaths.flame(size: size, stroke: stroke)
        case .hitRate:
            BrandIconPaths.percentMark(size: size, stroke: stroke)
        case .deductions:
            deductionsGlyph(size: size, stroke: stroke)
        case .teamStats, .chart:
            chartGlyph(size: size, stroke: stroke, chamfer: chamfer)
        case .recentActivity:
            BrandIconPaths.clock(size: size, stroke: stroke)
        case .document:
            BrandIconPaths.documentFolded(size: size, stroke: stroke, chamfer: chamfer)
        case .plus:
            plusGlyph(size: size, stroke: stroke)
        case .checkmark:
            checkGlyph(size: size, stroke: stroke)
        case .warning:
            BrandIconPaths.warningTriangle(size: size, stroke: stroke)
        case .skills:
            ZStack {
                BrandIconPaths.strokeRect(
                    width: size * 0.72,
                    height: size * 0.72,
                    chamfer: chamfer,
                    stroke: stroke
                )
                BrandIconPaths.star(size: size * 0.55, stroke: stroke)
            }
        case .calendar:
            calendarGlyph(size: size, stroke: stroke, chamfer: chamfer)
        }
    }

  // MARK: - Composed glyphs

    @ViewBuilder
    private func athletesGroup(size: CGFloat, stroke: CGFloat, chamfer: CGFloat) -> some View {
        if size <= 30 {
            ZStack {
                BrandIconPaths.person(
                    in: size,
                    center: CGPoint(x: size * 0.36, y: size * 0.54),
                    scale: 0.58,
                    stroke: stroke,
                    chamfer: chamfer
                )
                BrandIconPaths.person(
                    in: size,
                    center: CGPoint(x: size * 0.64, y: size * 0.54),
                    scale: 0.58,
                    stroke: stroke,
                    chamfer: chamfer
                )
            }
        } else {
            ZStack {
                BrandIconPaths.person(
                    in: size,
                    center: CGPoint(x: size * 0.32, y: size * 0.56),
                    scale: 0.46,
                    stroke: stroke,
                    chamfer: chamfer
                )
                BrandIconPaths.person(
                    in: size,
                    center: CGPoint(x: size * 0.68, y: size * 0.56),
                    scale: 0.46,
                    stroke: stroke,
                    chamfer: chamfer
                )
                BrandIconPaths.person(
                    in: size,
                    center: CGPoint(x: size * 0.5, y: size * 0.48),
                    scale: 0.56,
                    stroke: stroke,
                    chamfer: chamfer
                )
            }
        }
    }

    private func addAthleteGlyph(size: CGFloat, stroke: CGFloat, chamfer: CGFloat) -> some View {
        ZStack {
            BrandIconPaths.person(
                in: size,
                center: CGPoint(x: size * 0.42, y: size * 0.52),
                scale: 0.55,
                stroke: stroke,
                chamfer: chamfer
            )
            plusGlyph(size: size * 0.45, stroke: stroke)
                .offset(x: size * 0.22, y: size * 0.18)
        }
    }

    private func moreGlyph(size: CGFloat, stroke: CGFloat, chamfer: CGFloat) -> some View {
        HStack(spacing: size * 0.12) {
            ForEach(0..<3, id: \.self) { _ in
                Circle()
                    .frame(width: stroke * 1.35, height: stroke * 1.35)
            }
        }
        .frame(width: size, height: size)
    }

    private func playGlyph(size: CGFloat, stroke: CGFloat) -> some View {
        Path { path in
            let inset = size * 0.22
            path.move(to: CGPoint(x: inset, y: size * 0.18))
            path.addLine(to: CGPoint(x: size - inset, y: size * 0.5))
            path.addLine(to: CGPoint(x: inset, y: size * 0.82))
            path.closeSubpath()
        }
        .strokedPath(StrokeStyle(lineWidth: stroke, lineJoin: .miter))
    }

    private func difficultyGlyph(size: CGFloat, stroke: CGFloat, chamfer: CGFloat) -> some View {
        HStack(spacing: size * 0.1) {
            VStack(alignment: .leading, spacing: size * 0.12) {
                ForEach(0..<3, id: \.self) { _ in
                    ChamferedRectOutline(chamfer: chamfer * 0.35)
                        .stroke(style: StrokeStyle(lineWidth: stroke))
                        .frame(width: size * 0.14, height: size * 0.14)
                }
            }
            VStack(alignment: .leading, spacing: size * 0.14) {
                ForEach(0..<3, id: \.self) { _ in
                    Rectangle()
                        .frame(width: size * 0.28, height: stroke * 0.85)
                }
            }
        }
    }

    private func deductionsGlyph(size: CGFloat, stroke: CGFloat) -> some View {
        ZStack {
            Circle()
                .stroke(style: StrokeStyle(lineWidth: stroke))
                .frame(width: size * 0.72, height: size * 0.72)
            Rectangle()
                .frame(width: size * 0.34, height: stroke)
        }
    }

    private func chartGlyph(size: CGFloat, stroke: CGFloat, chamfer: CGFloat) -> some View {
        HStack(alignment: .bottom, spacing: size * 0.1) {
            ChamferedRectOutline(chamfer: chamfer * 0.35)
                .stroke(style: StrokeStyle(lineWidth: stroke))
                .frame(width: size * 0.18, height: size * 0.32)
            ChamferedRectOutline(chamfer: chamfer * 0.35)
                .stroke(style: StrokeStyle(lineWidth: stroke))
                .frame(width: size * 0.18, height: size * 0.52)
            ChamferedRectOutline(chamfer: chamfer * 0.35)
                .stroke(style: StrokeStyle(lineWidth: stroke))
                .frame(width: size * 0.18, height: size * 0.72)
        }
    }

    private func plusGlyph(size: CGFloat, stroke: CGFloat) -> some View {
        Path { path in
            let cx = size * 0.5
            let cy = size * 0.5
            let arm = size * 0.26
            path.move(to: CGPoint(x: cx - arm, y: cy))
            path.addLine(to: CGPoint(x: cx + arm, y: cy))
            path.move(to: CGPoint(x: cx, y: cy - arm))
            path.addLine(to: CGPoint(x: cx, y: cy + arm))
        }
        .strokedPath(StrokeStyle(lineWidth: stroke, lineCap: .square))
    }

    private func checkGlyph(size: CGFloat, stroke: CGFloat) -> some View {
        Path { path in
            path.move(to: CGPoint(x: size * 0.22, y: size * 0.52))
            path.addLine(to: CGPoint(x: size * 0.42, y: size * 0.72))
            path.addLine(to: CGPoint(x: size * 0.78, y: size * 0.32))
        }
        .strokedPath(StrokeStyle(lineWidth: stroke, lineCap: .square, lineJoin: .miter))
    }

    private func calendarGlyph(size: CGFloat, stroke: CGFloat, chamfer: CGFloat) -> some View {
        ZStack {
            BrandIconPaths.strokeRect(
                width: size * 0.76,
                height: size * 0.78,
                chamfer: chamfer,
                stroke: stroke
            )
            Rectangle()
                .frame(width: size * 0.76, height: stroke)
                .offset(y: -size * 0.14)
            HStack(spacing: size * 0.08) {
                ForEach(0..<3, id: \.self) { _ in
                    Rectangle()
                        .frame(width: stroke, height: size * 0.14)
                        .offset(y: -size * 0.28)
                }
            }
        }
    }
}