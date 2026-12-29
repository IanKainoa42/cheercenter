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
            ZStack {
                glyphContent(size: size, stroke: stroke, chamfer: chamfer)
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
        }
        .aspectRatio(1, contentMode: .fit)
    }

    @ViewBuilder
    private func glyphContent(size: CGFloat, stroke: CGFloat, chamfer: CGFloat) -> some View {
        switch kind {
        case .overview:
            overviewGlyph(size: size, stroke: stroke, chamfer: chamfer)
        case .athletes:
            athletesGlyph(size: size, stroke: stroke, chamfer: chamfer)
        case .stuntGroups:
            stuntGroupsGlyph(size: size, stroke: stroke, chamfer: chamfer)
        case .routine:
            routineGlyph(size: size, stroke: stroke, chamfer: chamfer)
        case .scoresheet:
            documentGlyph(size: size, stroke: stroke, chamfer: chamfer, lines: 3)
        case .practice:
            playGlyph(size: size, stroke: stroke, chamfer: chamfer)
        case .competition:
            trophyGlyph(size: size, stroke: stroke, chamfer: chamfer)
        case .more:
            moreGlyph(size: size, stroke: stroke, chamfer: chamfer)
        case .runThrough:
            documentGlyph(size: size, stroke: stroke, chamfer: chamfer, lines: 2)
        case .roster:
            athletesGlyph(size: size, stroke: stroke, chamfer: chamfer)
        case .edit:
            editGlyph(size: size, stroke: stroke, chamfer: chamfer)
        case .play:
            playGlyph(size: size, stroke: stroke, chamfer: chamfer)
        case .addAthlete:
            addAthleteGlyph(size: size, stroke: stroke, chamfer: chamfer)
        case .difficulty:
            difficultyGlyph(size: size, stroke: stroke, chamfer: chamfer)
        case .settings:
            settingsGlyph(size: size, stroke: stroke, chamfer: chamfer)
        case .hitStreak:
            hitStreakGlyph(size: size, stroke: stroke, chamfer: chamfer)
        case .hitRate:
            hitRateGlyph(size: size, stroke: stroke, chamfer: chamfer)
        case .deductions:
            deductionsGlyph(size: size, stroke: stroke, chamfer: chamfer)
        case .teamStats, .chart:
            chartGlyph(size: size, stroke: stroke, chamfer: chamfer)
        case .recentActivity:
            recentGlyph(size: size, stroke: stroke, chamfer: chamfer)
        case .document:
            documentGlyph(size: size, stroke: stroke, chamfer: chamfer, lines: 3)
        case .plus:
            plusGlyph(size: size, stroke: stroke, chamfer: chamfer)
        case .checkmark:
            checkGlyph(size: size, stroke: stroke)
        case .warning:
            warningGlyph(size: size, stroke: stroke, chamfer: chamfer)
        case .emptyTeam:
            athletesGlyph(size: size, stroke: stroke, chamfer: chamfer)
        case .skills:
            skillsGlyph(size: size, stroke: stroke, chamfer: chamfer)
        case .calendar:
            calendarGlyph(size: size, stroke: stroke, chamfer: chamfer)
        }
    }

    // MARK: - Primitives

    private func strokePath(_ shape: some Shape, stroke: CGFloat) -> some View {
        shape.stroke(style: StrokeStyle(lineWidth: stroke, lineCap: .square, lineJoin: .miter))
    }

    // MARK: - Glyphs

    private func overviewGlyph(size: CGFloat, stroke: CGFloat, chamfer: CGFloat) -> some View {
        let w = size
        let base = CGRect(x: w * 0.18, y: w * 0.42, width: w * 0.64, height: w * 0.46)
        return ZStack {
            Path { path in
                let roofY = w * 0.22
                let left = w * 0.2
                let right = w * 0.8
                let mid = w * 0.5
                path.move(to: CGPoint(x: left, y: w * 0.42))
                path.addLine(to: CGPoint(x: mid, y: roofY))
                path.addLine(to: CGPoint(x: right, y: w * 0.42))
            }
            .strokedPath(StrokeStyle(lineWidth: stroke, lineCap: .square))
            strokePath(ChamferedRectOutline(chamfer: chamfer), stroke: stroke)
                .frame(width: base.width, height: base.height)
                .position(x: base.midX, y: base.midY)
        }
    }

    private func athletesGlyph(size: CGFloat, stroke: CGFloat, chamfer: CGFloat) -> some View {
        let gap = size * BrandIconMetrics.latchGapRatio
        let pw = (size - gap * 2) / 3
        return HStack(alignment: .bottom, spacing: gap) {
            strokePath(ChamferedRectOutline(chamfer: chamfer), stroke: stroke)
                .frame(width: pw, height: size * 0.72)
            strokePath(ChamferedRectOutline(chamfer: chamfer), stroke: stroke)
                .frame(width: pw, height: size * 0.88)
            strokePath(ChamferedRectOutline(chamfer: chamfer), stroke: stroke)
                .frame(width: pw, height: size * 0.65)
        }
        .frame(width: size, height: size)
    }

    private func stuntGroupsGlyph(size: CGFloat, stroke: CGFloat, chamfer: CGFloat) -> some View {
        let gap = size * BrandIconMetrics.latchGapRatio
        let cell = (size - gap) / 2
        return VStack(spacing: gap) {
            HStack(spacing: gap) {
                strokePath(ChamferedRectOutline(chamfer: chamfer * 0.7), stroke: stroke)
                    .frame(width: cell, height: cell)
                strokePath(ChamferedRectOutline(chamfer: chamfer * 0.7), stroke: stroke)
                    .frame(width: cell, height: cell)
            }
            HStack(spacing: gap) {
                strokePath(ChamferedRectOutline(chamfer: chamfer * 0.7), stroke: stroke)
                    .frame(width: cell, height: cell)
                strokePath(ChamferedRectOutline(chamfer: chamfer * 0.7), stroke: stroke)
                    .frame(width: cell, height: cell)
            }
        }
        .frame(width: size, height: size)
    }

    private func routineGlyph(size: CGFloat, stroke: CGFloat, chamfer: CGFloat) -> some View {
        ZStack {
            strokePath(ChamferedRectOutline(chamfer: chamfer), stroke: stroke)
                .frame(width: size * 0.78, height: size * 0.82)
            VStack(spacing: size * 0.1) {
                ForEach(0..<3, id: \.self) { _ in
                    Rectangle()
                        .frame(width: size * 0.48, height: stroke * 0.9)
                }
            }
        }
    }

    private func documentGlyph(size: CGFloat, stroke: CGFloat, chamfer: CGFloat, lines: Int) -> some View {
        ZStack {
            strokePath(ChamferedRectOutline(chamfer: chamfer), stroke: stroke)
                .frame(width: size * 0.7, height: size * 0.82)
            VStack(spacing: size * 0.09) {
                ForEach(0..<lines, id: \.self) { index in
                    Rectangle()
                        .frame(width: size * (index == 0 ? 0.38 : 0.48), height: stroke * 0.85)
                }
            }
            .offset(y: size * 0.04)
        }
    }

    private func playGlyph(size: CGFloat, stroke: CGFloat, chamfer: CGFloat) -> some View {
        Path { path in
            let inset = size * 0.2
            path.move(to: CGPoint(x: inset, y: size * 0.18))
            path.addLine(to: CGPoint(x: size - inset, y: size * 0.5))
            path.addLine(to: CGPoint(x: inset, y: size * 0.82))
            path.closeSubpath()
        }
        .strokedPath(StrokeStyle(lineWidth: stroke, lineJoin: .miter))
    }

    private func trophyGlyph(size: CGFloat, stroke: CGFloat, chamfer: CGFloat) -> some View {
        ZStack {
            strokePath(ChamferedRectOutline(chamfer: chamfer * 0.6), stroke: stroke)
                .frame(width: size * 0.44, height: size * 0.38)
                .offset(y: -size * 0.16)
            Rectangle()
                .frame(width: size * 0.52, height: stroke)
                .offset(y: size * 0.06)
            strokePath(ChamferedRectOutline(chamfer: chamfer * 0.5), stroke: stroke)
                .frame(width: size * 0.28, height: size * 0.22)
                .offset(y: size * 0.2)
        }
    }

    private func moreGlyph(size: CGFloat, stroke: CGFloat, chamfer: CGFloat) -> some View {
        HStack(spacing: size * 0.12) {
            ForEach(0..<3, id: \.self) { _ in
                ChamferedRectOutline(chamfer: chamfer * 0.4)
                    .frame(width: size * 0.16, height: size * 0.16)
            }
        }
        .frame(width: size, height: size)
    }

    private func editGlyph(size: CGFloat, stroke: CGFloat, chamfer: CGFloat) -> some View {
        Path { path in
            path.move(to: CGPoint(x: size * 0.22, y: size * 0.78))
            path.addLine(to: CGPoint(x: size * 0.78, y: size * 0.22))
        }
        .strokedPath(StrokeStyle(lineWidth: stroke, lineCap: .square))
    }

    private func addAthleteGlyph(size: CGFloat, stroke: CGFloat, chamfer: CGFloat) -> some View {
        ZStack {
            strokePath(ChamferedRectOutline(chamfer: chamfer), stroke: stroke)
                .frame(width: size * 0.22, height: size * 0.5)
                .offset(x: -size * 0.18, y: size * 0.12)
            Path { path in
                let cx = size * 0.68
                let cy = size * 0.42
                let arm = size * 0.16
                path.move(to: CGPoint(x: cx - arm, y: cy))
                path.addLine(to: CGPoint(x: cx + arm, y: cy))
                path.move(to: CGPoint(x: cx, y: cy - arm))
                path.addLine(to: CGPoint(x: cx, y: cy + arm))
            }
            .strokedPath(StrokeStyle(lineWidth: stroke, lineCap: .square))
        }
    }

    private func difficultyGlyph(size: CGFloat, stroke: CGFloat, chamfer: CGFloat) -> some View {
        HStack(spacing: size * 0.1) {
            VStack(alignment: .leading, spacing: size * 0.12) {
                ForEach(0..<3, id: \.self) { _ in
                    ChamferedRectOutline(chamfer: chamfer * 0.35)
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

    private func settingsGlyph(size: CGFloat, stroke: CGFloat, chamfer: CGFloat) -> some View {
        ZStack {
            ChamferedRectOutline(chamfer: chamfer)
                .frame(width: size * 0.36, height: size * 0.36)
            ForEach(0..<4, id: \.self) { index in
                Rectangle()
                    .frame(width: stroke, height: size * 0.22)
                    .offset(y: -size * 0.34)
                    .rotationEffect(.degrees(Double(index) * 90))
            }
        }
    }

    private func hitStreakGlyph(size: CGFloat, stroke: CGFloat, chamfer: CGFloat) -> some View {
        HStack(alignment: .bottom, spacing: size * 0.08) {
            ForEach([0.35, 0.55, 0.75, 0.95], id: \.self) { ratio in
                ChamferedRectOutline(chamfer: chamfer * 0.4)
                    .frame(width: size * 0.16, height: size * CGFloat(ratio))
            }
        }
    }

    private func hitRateGlyph(size: CGFloat, stroke: CGFloat, chamfer: CGFloat) -> some View {
        ZStack {
            strokePath(ChamferedRectOutline(chamfer: chamfer), stroke: stroke)
                .frame(width: size * 0.72, height: size * 0.72)
            Text("%")
                .font(.system(size: size * 0.38, weight: .bold, design: .rounded))
        }
    }

    private func deductionsGlyph(size: CGFloat, stroke: CGFloat, chamfer: CGFloat) -> some View {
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
                .frame(width: size * 0.18, height: size * 0.32)
            ChamferedRectOutline(chamfer: chamfer * 0.35)
                .frame(width: size * 0.18, height: size * 0.52)
            ChamferedRectOutline(chamfer: chamfer * 0.35)
                .frame(width: size * 0.18, height: size * 0.72)
        }
    }

    private func recentGlyph(size: CGFloat, stroke: CGFloat, chamfer: CGFloat) -> some View {
        ZStack {
            Circle()
                .stroke(style: StrokeStyle(lineWidth: stroke))
                .frame(width: size * 0.62, height: size * 0.62)
            Path { path in
                path.move(to: CGPoint(x: size * 0.5, y: size * 0.5))
                path.addLine(to: CGPoint(x: size * 0.5, y: size * 0.28))
                path.addLine(to: CGPoint(x: size * 0.66, y: size * 0.5))
            }
            .strokedPath(StrokeStyle(lineWidth: stroke, lineCap: .square, lineJoin: .miter))
        }
    }

    private func plusGlyph(size: CGFloat, stroke: CGFloat, chamfer: CGFloat) -> some View {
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

    private func warningGlyph(size: CGFloat, stroke: CGFloat, chamfer: CGFloat) -> some View {
        Path { path in
            path.move(to: CGPoint(x: size * 0.5, y: size * 0.14))
            path.addLine(to: CGPoint(x: size * 0.86, y: size * 0.82))
            path.addLine(to: CGPoint(x: size * 0.14, y: size * 0.82))
            path.closeSubpath()
        }
        .strokedPath(StrokeStyle(lineWidth: stroke, lineJoin: .miter))
    }

    private func skillsGlyph(size: CGFloat, stroke: CGFloat, chamfer: CGFloat) -> some View {
        strokePath(ChamferedRectOutline(chamfer: chamfer), stroke: stroke)
            .frame(width: size * 0.7, height: size * 0.7)
    }

    private func calendarGlyph(size: CGFloat, stroke: CGFloat, chamfer: CGFloat) -> some View {
        ZStack {
            strokePath(ChamferedRectOutline(chamfer: chamfer), stroke: stroke)
                .frame(width: size * 0.76, height: size * 0.78)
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