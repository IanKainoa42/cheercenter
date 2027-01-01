import SwiftUI

struct ProblematicSkillsCard: View {
    let skills: [ProblematicSkill]

    var body: some View {
        DashboardCard(title: "Risk Analysis", icon: .warning) {
            if skills.isEmpty {
                CompactEmptyStateView(
                    message: "No high-risk skills identified.",
                    systemImage: "checkmark.shield.fill",
                    iconColor: AppConfiguration.Performance.perfectColor
                )
                .padding()
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(skills.prefix(5).enumerated()), id: \.element.id) {
                        index, skill in
                        HStack {
                            VStack(alignment: .leading) {
                                Text(skill.name)
                                    .font(.subheadline)
                                    .fontWeight(.medium)
                                Text("\(skill.misses) misses / \(skill.attempts) attempts")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }

                            Spacer()

                            VStack(alignment: .trailing) {
                                Text(String(format: "%.0f%%", skill.hitRate * 100))
                                    .font(.callout)
                                    .fontWeight(.bold)
                                    .foregroundColor(
                                        AppConfiguration.Performance.tierColor(forHitRate: skill.hitRate))

                                Text("Hit Rate")
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                            }
                        }
                        .padding(.vertical, 8)

                        if index < min(skills.count, 5) - 1 {
                            Divider()
                        }
                    }

                    if skills.count > 5 {
                        Text("And \(skills.count - 5) more...")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .padding(.top, 8)
                    }
                }
            }
        }
    }
}

struct CategoryStatsView: View {
    let stats: [CategoryHitRate]
    var onStartPractice: (() -> Void)?
    @State private var showGlossary = false

    var body: some View {
        DashboardCard(title: "Category Breakdown", icon: .chart, action: {
            GlossaryHelpButton(isPresented: $showGlossary)
        }) {
            if stats.isEmpty {
                CompactEmptyStateView(
                    message: "Log run-thrus to see category hit rates"
                ) {
                    if let onStartPractice {
                        Button(action: onStartPractice) {
                            Label {
                                Text("Start Run-Thru")
                            } icon: {
                                BrandIconView(icon: .play, size: 16)
                            }
                                .font(.subheadline.weight(.medium))
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(AppConfiguration.Colors.primary)
                    }
                }
                .padding(.vertical, AppConfiguration.UI.smallPadding)
            } else {
                VStack(spacing: 12) {
                    ForEach(stats) { stat in
                        HStack {
                            Text(stat.category)
                                .font(.footnote)
                                .fontWeight(.medium)
                                .frame(width: 80, alignment: .leading)

                            GeometryReader { geometry in
                                ZStack(alignment: .leading) {
                                    Capsule()
                                        .fill(AppConfiguration.Colors.secondaryBackground)
                                        .frame(height: 8)

                                    Capsule()
                                        .fill(color(for: stat.hitRate))
                                        .frame(
                                            width: max(0, geometry.size.width * stat.hitRate),
                                            height: 8)
                                }
                            }
                            .frame(height: 8)

                            Text(String(format: "%.0f%%", stat.hitRate * 100))
                                .font(.caption)
                                .fontWeight(.bold)
                                .foregroundColor(.secondary)
                                .frame(width: 35, alignment: .trailing)
                        }
                    }
                }
            }
        }
        .sheet(isPresented: $showGlossary) {
            GlossaryView()
        }
    }

    private func color(for rate: Double) -> Color {
        AppConfiguration.Performance.tierColor(forHitRate: rate)
    }
}
