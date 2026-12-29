import SwiftUI

struct MostDeductedSkillsCard: View {
    let stats: [SkillDeductionStat]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Header
            HStack {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundColor(AppConfiguration.Performance.issueColor)
                Text("Most Deducted Skills")
                    .font(.headline)
                Spacer()
            }

            if stats.isEmpty {
                CompactEmptyStateView(message: "No deductions recorded yet", style: .plain)
            } else {
                VStack(spacing: 12) {
                    ForEach(stats) { stat in
                        HStack {
                            Text(stat.skillName)
                                .font(.subheadline)
                                .fontWeight(.medium)

                            Spacer()

                            VStack(alignment: .trailing, spacing: 2) {
                                Text("\(stat.deductionCount) deductions")
                                    .font(.caption)
                                    .fontWeight(.bold)
                                    .foregroundColor(.primary)

                                Text(String(format: "-%.1f pts", stat.totalDeductionPoints))
                                    .font(.caption2)
                                    .foregroundColor(AppConfiguration.Performance.deductionColor)
                            }
                        }

                        if stat.id != stats.last?.id {
                            Divider()
                        }
                    }
                }
            }
        }
        .padding()
        .background(AppConfiguration.Colors.cardBackground)
        .cornerRadius(AppConfiguration.UI.mediumCornerRadius)
        .shadow(color: AppConfiguration.UI.Shadow.color, radius: AppConfiguration.UI.Shadow.radius, x: AppConfiguration.UI.Shadow.x, y: AppConfiguration.UI.Shadow.y)
    }
}
