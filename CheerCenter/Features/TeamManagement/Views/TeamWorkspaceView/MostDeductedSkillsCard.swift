import SwiftUI

struct MostDeductedSkillsCard: View {
    let stats: [SkillDeductionStat]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Header
            HStack {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundColor(.orange)
                Text("Most Deducted Skills")
                    .font(.headline)
                Spacer()
            }

            if stats.isEmpty {
                Text("No deductions recorded yet")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 8)
            } else {
                VStack(spacing: 12) {
                    ForEach(stats) { stat in
                        HStack {
                            Text(stat.skillName)
                                .font(.subheadline)
                                .fontWeight(.medium)
                                .lineLimit(1)

                            Spacer()

                            VStack(alignment: .trailing, spacing: 2) {
                                Text("\(stat.deductionCount) deductions")
                                    .font(.caption)
                                    .fontWeight(.bold)
                                    .foregroundColor(.primary)

                                Text(String(format: "-%.1f pts", stat.totalDeductionPoints))
                                    .font(.caption2)
                                    .foregroundColor(.red)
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
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.05), radius: 2, x: 0, y: 1)
    }
}
