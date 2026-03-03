import SwiftUI

struct ProblematicSkillsCard: View {
    let skills: [ProblematicSkill]

    var body: some View {
        DashboardCard(title: "Risk Analysis", icon: "exclamationmark.shield.fill") {
            if skills.isEmpty {
                HStack {
                    Image(systemName: "checkmark.shield.fill")
                        .foregroundColor(.green)
                    Text("No high-risk skills identified.")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .center)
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
                                    .foregroundColor(.red)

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
        DashboardCard(title: "Category Breakdown", icon: "chart.pie.fill", action: {
            GlossaryHelpButton(isPresented: $showGlossary)
        }) {
            if stats.isEmpty {
                HStack {
                    Spacer()
                    VStack(spacing: AppConfiguration.UI.smallPadding) {
                        Text("Run practices to see category hit rates")
                            .font(.subheadline)
                            .foregroundColor(.secondary)

                        if let onStartPractice {
                            Button(action: onStartPractice) {
                                Label("Start Practice", systemImage: "play.circle.fill")
                                    .font(.subheadline.weight(.medium))
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(.green)
                        }
                    }
                    Spacer()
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
        switch rate {
        case 0.95...: return .green
        case 0.85..<0.95: return .yellow
        case 0.7..<0.85: return .orange
        default: return .red
        }
    }
}
