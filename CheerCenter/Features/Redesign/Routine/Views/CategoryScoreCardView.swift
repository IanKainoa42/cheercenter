import CheerRulesKit
import SwiftUI

struct CategoryScoreCardView: View {
    let displayName: String
    let color: Color
    let score: CategoryScore?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(displayName.uppercased())
                .font(.system(size: 10, weight: .semibold))
                .foregroundColor(RedesignColors.textSecondary)
                .kerning(0.5)
                .lineLimit(1)

            if let score {
                Text(String(format: "%.1f", score.total))
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundColor(color)

                Text(String(format: "of %.1f", score.maxTotal))
                    .font(.system(size: 12))
                    .foregroundColor(RedesignColors.textTertiary)

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 3)
                            .fill(RedesignColors.navBackground)
                            .frame(height: 6)

                        RoundedRectangle(cornerRadius: 3)
                            .fill(color)
                            .frame(
                                width: score.maxTotal > 0
                                    ? geo.size.width * CGFloat(score.total / score.maxTotal)
                                    : 0,
                                height: 6
                            )
                            .animation(.easeOut(duration: 0.4), value: score.total)
                    }
                }
                .frame(height: 6)
            } else {
                Text("—")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundColor(RedesignColors.textTertiary)

                Text("No data")
                    .font(.system(size: 12))
                    .foregroundColor(RedesignColors.textTertiary)

                RoundedRectangle(cornerRadius: 3)
                    .fill(RedesignColors.navBackground)
                    .frame(height: 6)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RedesignColors.cardBackground)
        .cornerRadius(12)
    }
}
