import SwiftUI

// MARK: - Gap Analysis Bar

/// Horizontal stacked bar showing earned vs lost points for a score category
struct GapAnalysisBar: View {
    let item: ScoreAnalyticsItem

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(item.category.rawValue)
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(.primary)
                    .lineLimit(1)

                Spacer()

                HStack(spacing: 4) {
                    Text(String(format: "%.2f", item.displayCurrent))
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundColor(.green)

                    if item.lost > 0 {
                        Text("/")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                        Text(String(format: "-%.2f", item.lost))
                            .font(.caption)
                            .fontWeight(.semibold)
                            .foregroundColor(.red)
                    }
                }
            }

            GeometryReader { geometry in
                let totalWidth = geometry.size.width
                let maxValue = item.displayMax
                let earnedWidth =
                    maxValue > 0 ? (item.displayCurrent / maxValue) * totalWidth : 0
                let lostWidth = maxValue > 0 ? (item.lost / maxValue) * totalWidth : 0

                HStack(spacing: 0) {
                    // Earned portion (green)
                    Rectangle()
                        .fill(Color.green)
                        .frame(width: earnedWidth)

                    // Lost portion (red)
                    if item.lost > 0 {
                        Rectangle()
                            .fill(Color.red.opacity(0.7))
                            .frame(width: lostWidth)
                    }

                    Spacer(minLength: 0)
                }
                .frame(height: 8)
                .background(Color(.systemGray5))
                .cornerRadius(AppConfiguration.UI.smallCornerRadius)
            }
            .frame(height: 8)
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(item.category.rawValue): \(String(format: "%.2f", item.displayCurrent)) earned, \(String(format: "%.2f", item.lost)) lost")
    }
}

// MARK: - Proficiency Radar View

/// Radar/polygon chart showing performance percentage by skill group
struct ProficiencyRadarView: View {
    let groupData: [GroupProficiency]

    private let minDimension: CGFloat = 200

    var body: some View {
        GeometryReader { geometry in
            let size = min(geometry.size.width, geometry.size.height, minDimension)
            let center = CGPoint(x: geometry.size.width / 2, y: geometry.size.height / 2)
            let radius = size / 2 - 30

            ZStack {
                // Background grid circles
                ForEach([0.25, 0.5, 0.75, 1.0], id: \.self) { level in
                    Circle()
                        .stroke(Color(.systemGray4), lineWidth: 1)
                        .frame(width: radius * 2 * level, height: radius * 2 * level)
                }

                // Axis lines
                ForEach(Array(groupData.enumerated()), id: \.element.id) { index, _ in
                    let angle = angleForIndex(index)
                    Path { path in
                        path.move(to: center)
                        path.addLine(
                            to: pointOnCircle(center: center, radius: radius, angle: angle))
                    }
                    .stroke(Color(.systemGray4), lineWidth: 1)
                }

                // Data polygon
                Path { path in
                    for (index, group) in groupData.enumerated() {
                        let angle = angleForIndex(index)
                        let value = CGFloat(group.percentage) / 100.0
                        let point = pointOnCircle(
                            center: center, radius: radius * value, angle: angle)

                        if index == 0 {
                            path.move(to: point)
                        } else {
                            path.addLine(to: point)
                        }
                    }
                    path.closeSubpath()
                }
                .fill(Color.green.opacity(0.2))

                Path { path in
                    for (index, group) in groupData.enumerated() {
                        let angle = angleForIndex(index)
                        let value = CGFloat(group.percentage) / 100.0
                        let point = pointOnCircle(
                            center: center, radius: radius * value, angle: angle)

                        if index == 0 {
                            path.move(to: point)
                        } else {
                            path.addLine(to: point)
                        }
                    }
                    path.closeSubpath()
                }
                .stroke(Color.green, lineWidth: 2)

                // Labels
                ForEach(Array(groupData.enumerated()), id: \.element.id) { index, group in
                    let angle = angleForIndex(index)
                    let labelRadius = radius + 20
                    let point = pointOnCircle(center: center, radius: labelRadius, angle: angle)

                    VStack(spacing: 2) {
                        Text(group.group.rawValue)
                            .font(.caption2)
                            .fontWeight(.medium)
                            .foregroundColor(.secondary)
                        Text("\(group.percentage)%")
                            .font(.caption2)
                            .fontWeight(.bold)
                            .foregroundColor(.primary)
                    }
                    .position(point)
                }
            }
        }
        .frame(minHeight: minDimension)
    }

    private func angleForIndex(_ index: Int) -> Double {
        let count = Double(groupData.count)
        guard count > 0 else { return 0 }
        return (Double(index) / count) * 2 * .pi - .pi / 2
    }

    private func pointOnCircle(center: CGPoint, radius: CGFloat, angle: Double) -> CGPoint {
        CGPoint(
            x: center.x + radius * CGFloat(cos(angle)),
            y: center.y + radius * CGFloat(sin(angle))
        )
    }
}

// MARK: - Priority Target Row

/// Row displaying a priority improvement target
struct PriorityTargetRow: View {
    let item: ScoreAnalyticsItem
    let rank: Int

    var body: some View {
        HStack(spacing: 12) {
            // Rank indicator
            ZStack {
                Circle()
                    .fill(rankColor.opacity(0.15))
                    .frame(width: 32, height: 32)
                Text("\(rank)")
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundColor(rankColor)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(item.group.rawValue)
                    .overlineStyle()
                    .foregroundColor(.secondary)
                Text(item.category.rawValue)
                    .font(.subheadline)
                    .fontWeight(.semibold)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text(String(format: "-%.2f", item.lost))
                    .font(.headline)
                    .fontWeight(.bold)
                    .foregroundColor(.red)
                Text("pts lost")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
        .padding()
        .background(AppConfiguration.Colors.secondaryBackground)
        .cornerRadius(AppConfiguration.UI.mediumCornerRadius)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(rank), \(item.group.rawValue), \(item.category.rawValue): \(String(format: "%.2f", item.lost)) points lost")
    }

    private var rankColor: Color {
        switch rank {
        case 1: return .red
        case 2: return .orange
        case 3: return .yellow
        default: return .secondary
        }
    }
}

// MARK: - Previews

#Preview("Gap Analysis Bar") {
    VStack {
        GapAnalysisBar(
            item: ScoreAnalyticsItem(
                id: "1",
                category: .stuntDifficulty,
                group: .stunts,
                label: "Stunt Difficulty",
                current: 4.0,
                maxScore: 4.5,
                baseSubtraction: 2.5
            )
        )
        GapAnalysisBar(
            item: ScoreAnalyticsItem(
                id: "2",
                category: .pyramidExecution,
                group: .pyramid,
                label: "Pyramid Execution",
                current: 3.5,
                maxScore: 4.0,
                baseSubtraction: 2.8
            )
        )
    }
    .padding()
}

#Preview("Priority Target Row") {
    VStack {
        PriorityTargetRow(
            item: ScoreAnalyticsItem(
                id: "1",
                category: .stuntExecution,
                group: .stunts,
                label: "Stunt Execution",
                current: 3.0,
                maxScore: 4.0,
                baseSubtraction: 2.8
            ),
            rank: 1
        )
    }
    .padding()
}
