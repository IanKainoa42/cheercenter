import SwiftUI

struct HomeDashboardView: View {
    @StateObject var viewModel: HomeDashboardViewModel

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12),
    ]

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                header
                ringSection
                categoryGrid
                startPracticeButton
                lastPracticeInfo
            }
            .padding(16)
        }
        .background(RedesignColors.background)
        .navigationTitle("Dashboard")
        .toolbar(.hidden, for: .navigationBar)
        .task {
            await viewModel.loadData()
        }
        .fullScreenCover(isPresented: $viewModel.showPracticeOverlay) {
            RunThruView(
                viewModel: RunThruViewModel(
                    team: viewModel.team,
                    runThruService: viewModel.runThruService
                ),
                onEnd: {
                    viewModel.showPracticeOverlay = false
                    Task { await viewModel.loadData() }
                }
            )
        }
    }

    // MARK: - Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(viewModel.teamName)
                .font(.system(size: 22, weight: .bold))
                .foregroundColor(RedesignColors.textPrimary)

            Text("Dashboard")
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(RedesignColors.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Ring

    private var ringSection: some View {
        HitRateRingView(hitRate: viewModel.overallHitRate)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
    }

    // MARK: - Category Grid

    private var categoryGrid: some View {
        LazyVGrid(columns: columns, spacing: 12) {
            CategoryTileView(
                displayName: "Stunts",
                color: RedesignColors.stunts,
                value: tileValue(viewModel.routineScore?.stunts.total),
                detail: scoreDetail(total: viewModel.routineScore?.stunts.total,
                                    max: viewModel.routineScore?.stunts.maxTotal)
            )
            CategoryTileView(
                displayName: "Pyramids",
                color: RedesignColors.pyramids,
                value: tileValue(viewModel.routineScore?.pyramid.total),
                detail: scoreDetail(total: viewModel.routineScore?.pyramid.total,
                                    max: viewModel.routineScore?.pyramid.maxTotal)
            )
            CategoryTileView(
                displayName: "Tumbling",
                color: RedesignColors.tumbling,
                value: tileValue(tumblingTotal),
                detail: tumblingDetail
            )
            CategoryTileView(
                displayName: "Tosses",
                color: RedesignColors.tosses,
                value: tileValue(viewModel.routineScore?.tosses.total),
                detail: scoreDetail(total: viewModel.routineScore?.tosses.total,
                                    max: viewModel.routineScore?.tosses.maxTotal)
            )
        }
    }

    // MARK: - Start Practice Button

    private var startPracticeButton: some View {
        Button {
            viewModel.showPracticeOverlay = true
        } label: {
            Text("Start Practice")
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(RedesignColors.stunts)
                .cornerRadius(14)
        }
        .padding(.top, 4)
    }

    // MARK: - Last Practice

    @ViewBuilder
    private var lastPracticeInfo: some View {
        if let date = viewModel.lastPracticeDate {
            HStack(spacing: 6) {
                Image(systemName: "clock")
                    .font(.system(size: 12))
                    .foregroundColor(RedesignColors.textTertiary)

                Text("Last practice \(date.formatted(.relative(presentation: .named)))")
                    .font(.system(size: 12))
                    .foregroundColor(RedesignColors.textTertiary)

                Text("·")
                    .foregroundColor(RedesignColors.textTertiary)
                    .accessibilityHidden(true)

                Text("\(viewModel.lastPracticeMistakeCount) mistakes")
                    .font(.system(size: 12))
                    .foregroundColor(RedesignColors.textTertiary)
            }
            .frame(maxWidth: .infinity, alignment: .center)
            .padding(.bottom, 8)
        }
    }

    // MARK: - Helpers

    private func tileValue(_ score: Double?) -> String {
        guard let score else { return "—" }
        return String(format: "%.1f", score)
    }

    private func scoreDetail(total: Double?, max: Double?) -> String? {
        guard let max, max > 0 else { return nil }
        return String(format: "/ %.1f pts", max)
    }

    private var tumblingTotal: Double? {
        guard let score = viewModel.routineScore else { return nil }
        return score.standingTumbling.total + score.runningTumbling.total
    }

    private var tumblingDetail: String? {
        guard let score = viewModel.routineScore else { return nil }
        let max = score.standingTumbling.maxTotal + score.runningTumbling.maxTotal
        guard max > 0 else { return nil }
        return String(format: "/ %.1f pts", max)
    }
}
