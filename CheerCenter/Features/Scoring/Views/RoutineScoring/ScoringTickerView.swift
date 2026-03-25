import CheerRulesKit
import Combine
import SwiftUI

// MARK: - Score Category Definition

/// Represents the different scoring categories in cheerleading routines.
/// Each category has specific scoring rules according to the United Scoring System (USS).
private enum TickerCategory: String, CaseIterable {
    case stunts
    case pyramid
    case standingTumbling
    case runningTumbling
    case tosses
    case jumps

    var title: String {
        switch self {
        case .stunts: return "STNT"
        case .pyramid: return "PYR"
        case .standingTumbling: return "STUM"
        case .runningTumbling: return "RTUM"
        case .tosses: return "TOSS"
        case .jumps: return "JMP"
        }
    }

    var fullTitle: String {
        switch self {
        case .stunts: return "Stunts"
        case .pyramid: return "Pyramid"
        case .standingTumbling: return "Standing Tumbling"
        case .runningTumbling: return "Running Tumbling"
        case .tosses: return "Tosses"
        case .jumps: return "Jumps"
        }
    }

    var glossaryEntry: GlossaryEntry? {
        GlossaryData.category(for: title)
    }

    /// Determines if this category displays Degree of Difficulty (DoD) and Max Participation (MP) metrics.
    ///
    /// **USS Scoring Rules:**
    /// - **Building categories with DoD/MP** (Stunts, Standing Tumbling, Running Tumbling) have:
    ///   - Difficulty score (based on skill level)
    ///   - Degree of Difficulty (DoD) - bonus for advanced variations
    ///   - Max Participation (MP) - bonus for athlete participation levels
    ///
    /// - **Pyramid** has only:
    ///   - Difficulty score (displayed as a range based on level-appropriate skills)
    ///   - No DoD or MP bonuses
    ///
    /// - **Non-building categories** (Tosses, Jumps) only have:
    ///   - Difficulty score
    ///   - No DoD or MP bonuses (these categories don't have participation thresholds)
    var showsExtendedMetrics: Bool {
        switch self {
        case .tosses, .jumps, .pyramid:
            return false
        case .stunts, .standingTumbling, .runningTumbling:
            return true
        }
    }

    /// Returns the corresponding CategoryScore from a RoutineScore
    func score(from routineScore: RoutineScore) -> CategoryScore {
        switch self {
        case .stunts: return routineScore.stunts
        case .pyramid: return routineScore.pyramid
        case .standingTumbling: return routineScore.standingTumbling
        case .runningTumbling: return routineScore.runningTumbling
        case .tosses: return routineScore.tosses
        case .jumps: return routineScore.jumps
        }
    }
}

// MARK: - Layout Configuration

/// Centralized layout constants for the scoring ticker view
private enum Layout {
    // Ticker dimensions
    static let tickerHeight: CGFloat = 60
    static let contentDuplicationSpacing: CGFloat = 50

    // Category spacing
    static let categorySpacing: CGFloat = 20
    static let metricSpacing: CGFloat = 10

    // Padding
    static let categoryHorizontalPadding: CGFloat = 12
    static let categoryVerticalPadding: CGFloat = 10
    static let totalScoreHorizontalPadding: CGFloat = 20
    static let totalScoreVerticalPadding: CGFloat = 8

    // Corner radius
    static let cardCornerRadius: CGFloat = 6

    // Grid
    static let gridStep: CGFloat = 10

    // Animation
    static let scrollSpeed: CGFloat = 0.5

    /// Color thresholds for score performance indicators
    enum ColorThresholds {
        static let excellent: Double = 0.95
        static let good: Double = 0.7
        static let fair: Double = 0.4

        static func color(for percent: Double) -> Color {
            if percent >= excellent { return .green }
            if percent >= good { return AppConfiguration.Colors.primary }
            if percent >= fair { return .orange }
            return .red
        }

        static func status(for percent: Double) -> String {
            if percent >= excellent { return "Excellent" }
            if percent >= good { return "Good" }
            if percent >= fair { return "Fair" }
            return "Needs Improvement"
        }
    }

    enum Palette {
        static let background = Color(uiColor: .secondarySystemBackground)
        static let cardBackground = Color(uiColor: .tertiarySystemBackground)
        static let border = Color(uiColor: .separator)
        static let helpButtonBackground = Color(uiColor: .systemBackground)
    }
}

// MARK: - Ticker Coordinator

/// Manages the scrolling animation for the ticker.
@MainActor
private class TickerCoordinator: ObservableObject {
    @Published var scrollOffset: CGFloat = 0
    private var contentWidth: CGFloat = 0
    private var isRunning = false
    private var cancellables = Set<AnyCancellable>()
    private var startTime: Date?

    func updateContentWidth(_ width: CGFloat) {
        contentWidth = width
        if width > 0 {
            start()
        } else {
            stop()
        }
    }

    func start() {
        guard contentWidth > 0 else {
            return
        }

        // Stop any existing timer before starting a new one
        if isRunning {
            stop()
        }

        isRunning = true
        startTime = Date()

        // Use a faster timer for smoother updates (60fps = ~0.0167s)
        Timer.publish(every: 0.016, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                guard let self = self else { return }
                if self.contentWidth > 0 {
                    // Update offset without animation - the frequent updates create smooth motion
                    self.scrollOffset -= Layout.scrollSpeed

                    // Reset seamlessly when we've scrolled past one full content width
                    if self.scrollOffset <= -self.contentWidth {
                        self.scrollOffset = 0
                    }
                }
            }
            .store(in: &cancellables)
    }

    func stop() {
        isRunning = false
        cancellables.removeAll()
        startTime = nil
    }
}

// MARK: - Main View

struct ScoringTickerView: View {
    let score: RoutineScore
    @Environment(\.horizontalSizeClass) var sizeClass
    @StateObject private var coordinator = TickerCoordinator()
    @State private var showGlossary = false

    var body: some View {
        VStack(spacing: 0) {
            Divider()

            GeometryReader { _ in
                ZStack(alignment: .leading) {
                    HStack(spacing: Layout.contentDuplicationSpacing) {
                        tickerContent
                        tickerContent
                    }
                    .fixedSize(horizontal: true, vertical: false)
                    .overlay(
                        GeometryReader { contentGeo in
                            Color.clear
                                .preference(
                                    key: ContentWidthPreferenceKey.self,
                                    value: contentGeo.size.width / 2)
                        }
                    )
                    .onPreferenceChange(ContentWidthPreferenceKey.self) { newHalfWidth in
                        coordinator.updateContentWidth(newHalfWidth)
                    }
                    .offset(x: coordinator.scrollOffset)
                    .animation(nil, value: coordinator.scrollOffset)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .onDisappear {
                    coordinator.stop()
                }
            }
            .frame(height: Layout.tickerHeight)
            .background(
                ZStack {
                    Layout.Palette.background
                    ScoreboardGrid()
                        .stroke(Layout.Palette.border.opacity(0.18), lineWidth: 1)
                }
            )
            .overlay(alignment: .trailing) {
                Button {
                    showGlossary = true
                } label: {
                    Image(systemName: "questionmark.circle.fill")
                        .font(.system(size: 20))
                        .foregroundColor(.primary.opacity(0.8))
                        .padding(AppConfiguration.UI.smallPadding)
                        .background(Layout.Palette.helpButtonBackground.opacity(0.9))
                        .clipShape(Circle())
                }
                .padding(.trailing, 8)
                .accessibilityLabel("Score Abbreviation Glossary")
                .accessibilityHint("Shows explanations for scoring abbreviations used in the ticker")
            }
            .overlay(
                Rectangle()
                    .stroke(Layout.Palette.border.opacity(0.4), lineWidth: 1)
                    .padding(.top, -1)
            )
            .clipped()
            .sheet(isPresented: $showGlossary) {
                GlossaryView()
            }
        }
    }

    private var tickerContent: some View {
        // Note: Using regular HStack instead of LazyHStack because both content copies
        // are always visible for seamless scrolling. LazyHStack would not provide
        // performance benefits since lazy loading only helps with off-screen content.
        HStack(spacing: Layout.categorySpacing) {
            ForEach(TickerCategory.allCases, id: \.self) { category in
                categoryItem(category: category)
            }

            totalScoreItem
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Scoring ticker")
    }

    private func categoryItem(category: TickerCategory) -> some View {
        let categoryScore = category.score(from: score)
        let percent =
            categoryScore.maxTotal > 0 ? (categoryScore.total / categoryScore.maxTotal) : 0
        let status = Layout.ColorThresholds.status(for: percent)

        let title = sizeClass == .regular ? category.fullTitle : category.title
        let tooltip = category.glossaryEntry?.tooltipText

        return HStack(spacing: Layout.metricSpacing) {
            categoryLabel(title, tooltip: tooltip)
            categoryMetrics(for: categoryScore, category: category)
        }
        .categoryCardStyle()
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(category.fullTitle) category")
        .accessibilityValue(
            "\(String(format: "%.1f", categoryScore.total)) out of \(String(format: "%.1f", categoryScore.maxTotal)) points, \(status)"
        )
    }

    private func categoryLabel(_ text: String, tooltip: String?) -> some View {
        let label = Text(text)
            .font(.system(size: 14, weight: .black, design: .monospaced))  // 14pt (slightly larger than 13, meaningful step)
            .foregroundColor(.primary)
            .padding(.trailing, 5)
            .lineLimit(1)
        return tooltipLabel(label, tooltip: tooltip)
    }

    private func categoryMetrics(for categoryScore: CategoryScore, category: TickerCategory)
        -> some View
    {
        Group {
            scoreMetric(
                label: "DIFF",
                value: categoryScore.difficulty,
                maxValue: categoryScore.maxDifficulty
            )

            if category.showsExtendedMetrics {
                if categoryScore.maxDegreeOfDifficulty > 0 {
                    scoreMetric(
                        label: "DOD",
                        value: categoryScore.degreeOfDifficulty,
                        maxValue: categoryScore.maxDegreeOfDifficulty
                    )
                }

                if categoryScore.maxParticipationBonusPossible > 0 {
                    scoreMetric(
                        label: "MP",
                        value: categoryScore.maxParticipationBonus,
                        maxValue: categoryScore.maxParticipationBonusPossible
                    )
                }
            }
        }
    }

    private var totalScoreItem: some View {
        TotalScoreItem(score: score)
    }

    private func scoreMetric(label: String, value: Double, maxValue: Double) -> some View {
        let percent = maxValue > 0 ? (value / maxValue) : 0
        let color = Layout.ColorThresholds.color(for: percent)
        let tooltip = GlossaryData.metric(for: label)?.tooltipText

        return VStack(alignment: .leading, spacing: 1) {
            tooltipLabel(
                Text(label)
                    .font(.system(size: 10, weight: .bold, design: .monospaced))  // 10pt (matches grid step)
                    .foregroundColor(.secondary)
                    .lineLimit(1),
                tooltip: tooltip
            )

            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(String(format: "%.1f", value))
                    .font(.system(size: 20, weight: .black, design: .monospaced))  // 20pt (2x grid step)
                    .foregroundColor(color)
                    .contentTransition(.numericText(countsDown: true))
                    .animation(.snappy, value: value)
                    .shadow(color: color.opacity(0.7), radius: 5)
                    .lineLimit(1)

                Text("/")
                    .font(.system(size: 10, weight: .light, design: .monospaced))  // 10pt
                    .foregroundColor(.secondary.opacity(0.6))

                Text(String(format: "%.1f", maxValue))
                    .font(.system(size: 12, weight: .bold, design: .monospaced))  // 12pt
                    .foregroundColor(.secondary.opacity(0.8))
                    .contentTransition(.numericText(countsDown: true))
                    .animation(.snappy, value: maxValue)
                    .lineLimit(1)
            }
        }
    }

    @ViewBuilder
    private func tooltipLabel(_ content: some View, tooltip: String?) -> some View {
        if let tooltip {
            content
                .help(tooltip)
                .accessibilityHint(tooltip)
        } else {
            content
        }
    }

    // MARK: - Supporting Views

    struct ScoreboardGrid: Shape {
        func path(in rect: CGRect) -> Path {
            var path = Path()

            for x in stride(from: 0, through: rect.width, by: Layout.gridStep) {
                path.move(to: CGPoint(x: x, y: 0))
                path.addLine(to: CGPoint(x: x, y: rect.height))
            }

            for y in stride(from: 0, through: rect.height, by: Layout.gridStep) {
                path.move(to: CGPoint(x: 0, y: y))
                path.addLine(to: CGPoint(x: rect.width, y: y))
            }

            return path
        }
    }

    private struct ContentWidthPreferenceKey: PreferenceKey {
        static var defaultValue: CGFloat = 0
        static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
            value = nextValue()
        }
    }
}

// MARK: - Subviews

private struct TotalScoreItem: View {
    let score: RoutineScore

    var body: some View {
        let percent = score.maxPossibleScore > 0 ? (score.totalScore / score.maxPossibleScore) : 0
        let percentFormatted = String(format: "%.0f", percent * 100)

        HStack(spacing: 16) {
            Text("TOTAL SCORE")
                .font(.system(size: 12, weight: .black, design: .monospaced))  // 12pt
                .foregroundColor(.cyan.opacity(0.8))
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)

            HStack(spacing: 4) {
                Text(String(format: "%.1f", score.totalScore))
                    .font(.system(size: 30, weight: .black, design: .monospaced))  // 30pt (3x grid)
                    .foregroundColor(.cyan)
                    .contentTransition(.numericText(countsDown: true))
                    .animation(.snappy, value: score.totalScore)
                    .shadow(color: .cyan.opacity(0.6), radius: 8)
                    .lineLimit(1)

                Text("/")
                    .font(.system(size: 20, weight: .light, design: .monospaced))  // 20pt
                    .foregroundColor(.secondary.opacity(0.7))

                Text(String(format: "%.1f", score.maxPossibleScore))
                    .font(.system(size: 20, weight: .bold, design: .monospaced))  // 20pt
                    .foregroundColor(.secondary)
                    .contentTransition(.numericText(countsDown: true))
                    .animation(.snappy, value: score.maxPossibleScore)
                    .lineLimit(1)
            }
        }
        .padding(.horizontal, Layout.totalScoreHorizontalPadding)
        .padding(.vertical, Layout.totalScoreVerticalPadding)
        .background(
            RoundedRectangle(cornerRadius: Layout.cardCornerRadius)
                .fill(Color.cyan.opacity(0.1))
        )
        .overlay(
            RoundedRectangle(cornerRadius: Layout.cardCornerRadius)
                .stroke(Color.cyan.opacity(0.3), lineWidth: 1)
        )
        .fixedSize(horizontal: true, vertical: false)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Total routine score")
        .accessibilityValue(
            "\(String(format: "%.1f", score.totalScore)) out of \(String(format: "%.1f", score.maxPossibleScore)) points, \(percentFormatted) percent"
        )
        .accessibilityHint("Overall difficulty score for the entire routine")
    }
}

// MARK: - View Extensions

extension View {
    fileprivate func categoryCardStyle() -> some View {
        self
            .padding(.horizontal, Layout.categoryHorizontalPadding)
            .padding(.vertical, Layout.categoryVerticalPadding)
            .background(
                RoundedRectangle(cornerRadius: Layout.cardCornerRadius)
                    .fill(Layout.Palette.cardBackground)
            )
            .overlay(
                RoundedRectangle(cornerRadius: Layout.cardCornerRadius)
                    .stroke(Layout.Palette.border.opacity(0.3), lineWidth: 1)
            )
            .fixedSize(horizontal: true, vertical: false)
    }
}

// MARK: - Preview

#Preview {
    ScoringTickerView(
        score: RoutineScore(
            standingTumbling: CategoryScore(
                difficulty: 3.5, degreeOfDifficulty: 0.4, maxParticipationBonus: 0.3,
                maxDifficulty: 5.0, maxDegreeOfDifficulty: 1.0, maxParticipationBonusPossible: 0.5),
            runningTumbling: CategoryScore(
                difficulty: 3.5, degreeOfDifficulty: 0.4, maxParticipationBonus: 0.3,
                maxDifficulty: 5.0, maxDegreeOfDifficulty: 1.0, maxParticipationBonusPossible: 0.5),
            stunts: CategoryScore(
                difficulty: 3.5, degreeOfDifficulty: 0.4, maxParticipationBonus: 0.3,
                maxDifficulty: 5.0, maxDegreeOfDifficulty: 1.0, maxParticipationBonusPossible: 0.5),
            tosses: CategoryScore(
                difficulty: 3.5, degreeOfDifficulty: 0.4, maxParticipationBonus: 0.3,
                maxDifficulty: 5.0, maxDegreeOfDifficulty: 1.0, maxParticipationBonusPossible: 0.5),
            jumps: CategoryScore(
                difficulty: 3.5, degreeOfDifficulty: 0.4, maxParticipationBonus: 0.3,
                maxDifficulty: 5.0, maxDegreeOfDifficulty: 1.0, maxParticipationBonusPossible: 0.5),
            pyramid: CategoryScore(
                difficulty: 3.5, degreeOfDifficulty: 0.4, maxParticipationBonus: 0.3,
                maxDifficulty: 5.0, maxDegreeOfDifficulty: 1.0, maxParticipationBonusPossible: 0.5)
        ))
}
