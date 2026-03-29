import SwiftUI

struct RoutineScorecardView: View {
    @StateObject var viewModel: RoutineScorecardViewModel

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12),
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                projectedScoreHeader
                categoryGrid
            }
            .padding(16)
        }
        .background(RedesignColors.background)
    }

    // MARK: - Subviews

    private var projectedScoreHeader: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Projected Score")
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(RedesignColors.textSecondary)
                .textCase(.uppercase)
                .kerning(0.5)

            HStack(alignment: .lastTextBaseline, spacing: 4) {
                Text(String(format: "%.1f", viewModel.totalScore))
                    .font(.system(size: 44, weight: .bold, design: .rounded))
                    .foregroundColor(RedesignColors.textPrimary)

                Text(String(format: "/ %.1f", viewModel.maxScore))
                    .font(.system(size: 20, weight: .regular))
                    .foregroundColor(RedesignColors.textSecondary)
            }

            if viewModel.maxScore > 0 {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(RedesignColors.navBackground)
                            .frame(height: 8)

                        RoundedRectangle(cornerRadius: 4)
                            .fill(RedesignColors.stunts)
                            .frame(
                                width: geo.size.width * CGFloat(viewModel.totalScore / viewModel.maxScore),
                                height: 8
                            )
                            .animation(.easeOut(duration: 0.5), value: viewModel.totalScore)
                    }
                }
                .frame(height: 8)
                .padding(.top, 4)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RedesignColors.cardBackground)
        .cornerRadius(14)
    }

    private var categoryGrid: some View {
        LazyVGrid(columns: columns, spacing: 12) {
            ForEach(viewModel.categoryScores, id: \.category.id) { pair in
                CategoryScoreCardView(
                    displayName: pair.category.displayName,
                    color: designColor(for: pair.category),
                    score: pair.score
                )
            }
        }
    }

    // MARK: - Helpers

    private func designColor(for category: RoutineDifficultyCategoryType) -> Color {
        switch category {
        case .stunts:           return RedesignColors.stunts
        case .pyramid:          return RedesignColors.pyramids
        case .tosses:           return RedesignColors.tosses
        case .standingTumbling: return RedesignColors.tumbling
        case .runningTumbling:  return RedesignColors.tumbling.opacity(0.75)
        case .jumps:            return RedesignColors.warning
        }
    }
}
