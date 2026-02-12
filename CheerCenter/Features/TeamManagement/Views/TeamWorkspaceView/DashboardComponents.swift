import SwiftUI

// MARK: - Generic Components

struct DashboardCard<Content: View, Action: View>: View {
    let title: String
    let icon: String
    let action: Action
    let content: Content

    init(
        title: String, icon: String, @ViewBuilder action: () -> Action,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.icon = icon
        self.action = action()
        self.content = content()
    }

    init(title: String, icon: String, @ViewBuilder content: () -> Content)
    where Action == EmptyView {
        self.title = title
        self.icon = icon
        self.action = EmptyView()
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: AppConfiguration.UI.listSpacing) {
            HStack {
                Label(title, systemImage: icon)
                    .font(.headline)
                    .foregroundColor(.secondary)
                Spacer()
                action
            }
            content
        }
        .padding(AppConfiguration.UI.cardPadding)
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(AppConfiguration.UI.mediumCornerRadius)
        .shadow(color: Color.black.opacity(0.05), radius: 5, x: 0, y: 2)
    }
}

// MARK: - Stats Components

struct StatCard: View {
    let title: String
    let value: String
    let subtitle: String?
    let icon: String?
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: AppConfiguration.UI.smallPadding) {
            HStack {
                Text(title)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .fontWeight(.medium)
                Spacer()
                if let icon = icon {
                    Image(systemName: icon)
                        .foregroundColor(color)
                        .font(.caption)
                }
            }

            Text(value)
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(.primary)

            if let subtitle = subtitle {
                Text(subtitle)
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
        .padding(AppConfiguration.UI.cardPadding)
        .background(Color(.tertiarySystemGroupedBackground))
        .cornerRadius(AppConfiguration.UI.mediumCornerRadius)
    }
}

struct TeamStatsView: View {
    let hitStreak: Int
    let runThroughsLast7Days: Int
    let hitPercentage: Double
    let totalDeductions: Double
    let skillsThrown: Int
    let skillsHit: Int

    var body: some View {
        DashboardCard(title: "Team Stats", icon: "chart.bar.fill") {
            VStack(spacing: AppConfiguration.UI.listSpacing) {
                // Row 1: Streak & Run-Throughs
                HStack(spacing: AppConfiguration.UI.listSpacing) {
                    StatCard(
                        title: "Hit Streak",
                        value: "\(hitStreak)",
                        subtitle: "Sessions",
                        icon: "flame.fill",
                        color: .orange
                    )

                    StatCard(
                        title: "Run-Throughs",
                        value: "\(runThroughsLast7Days)",
                        subtitle: "Last 7 Days",
                        icon: "clock.arrow.circlepath",
                        color: .blue
                    )
                }

                // Row 2: Hit % & Deductions
                HStack(spacing: AppConfiguration.UI.listSpacing) {
                    StatCard(
                        title: "Hit %",
                        value: String(format: "%.1f%%", hitPercentage * 100),
                        subtitle: "\(skillsHit)/\(skillsThrown) Skills",
                        icon: "target",
                        color: .green
                    )

                    StatCard(
                        title: "Deductions",
                        value: String(format: "%.2f", totalDeductions),
                        subtitle: "Season Total",
                        icon: "minus.circle.fill",
                        color: .red
                    )
                }
            }
        }
    }
}

// MARK: - Competition Components

struct CompetitionStatsView: View {
    let upcomingCompetition: Competition?
    let daysUntil: Int?
    var onAddCompetition: (() -> Void)?

    var body: some View {
        DashboardCard(title: "Competition", icon: "trophy.fill") {
            if let competition = upcomingCompetition, let days = daysUntil {
                VStack(spacing: AppConfiguration.UI.listSpacing) {
                    HStack {
                        VStack(alignment: .leading, spacing: AppConfiguration.UI.smallPadding / 2) {
                            Text(competition.name ?? "Upcoming Competition")
                                .font(.headline)
                            if let location = competition.location {
                                Text(location)
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                            }
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: AppConfiguration.UI.smallPadding / 2) {
                            Text("\(days)")
                                .font(.largeTitle)
                                .fontWeight(.bold)
                                .foregroundColor(.purple)
                            Text("Days")
                                .font(.caption)
                                .fontWeight(.bold)
                                .foregroundColor(.purple)
                        }
                    }

                    if let date = competition.date {
                        HStack(spacing: AppConfiguration.UI.smallPadding) {
                            Image(systemName: "calendar")
                            Text(date.formatted(date: .long, time: .omitted))
                        }
                        .font(.caption)
                        .foregroundColor(.secondary)
                    }
                }
            } else {
                HStack {
                    Spacer()
                    VStack(spacing: AppConfiguration.UI.smallPadding) {
                        Image(systemName: "trophy.circle")
                            .font(.largeTitle)
                            .foregroundColor(.secondary.opacity(0.5))
                        Text("No upcoming competitions")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        
                        if let onAddCompetition {
                            Button(action: onAddCompetition) {
                                Label("Schedule Competition", systemImage: "calendar.badge.plus")
                                    .font(.subheadline.weight(.medium))
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(.purple)
                            .padding(.top, AppConfiguration.UI.smallPadding)
                        }
                    }
                    Spacer()
                }
                .padding(.vertical, AppConfiguration.UI.mediumPadding)
            }
        }
    }
}

// MARK: - Routine Components

struct RoutineCompositionCard: View {
    let skillCounts: [CategorySkillCount]
    var onGoToRoutine: (() -> Void)?
    @State private var showAbbreviationLegend = false

    var body: some View {
        DashboardCard(title: "Routine Composition", icon: "doc.text.fill", action: {
            Button {
                showAbbreviationLegend = true
            } label: {
                Image(systemName: "questionmark.circle")
                    .font(.body)
                    .foregroundColor(.secondary)
            }
            .accessibilityLabel("Scoring abbreviation guide")
            .accessibilityHint("Shows explanations for scoring categories and abbreviations")
        }) {
            if skillCounts.isEmpty {
                HStack {
                    Spacer()
                    VStack(spacing: AppConfiguration.UI.smallPadding) {
                        Image(systemName: "doc.text.magnifyingglass")
                            .font(.largeTitle)
                            .foregroundColor(.secondary.opacity(0.5))
                        Text("No routine data available")
                            .font(.subheadline)
                            .foregroundColor(.secondary)

                        if let onGoToRoutine {
                            Button(action: onGoToRoutine) {
                                Label("Build Routine", systemImage: "list.bullet.rectangle")
                                    .font(.subheadline.weight(.medium))
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(.orange)
                            .padding(.top, AppConfiguration.UI.smallPadding)
                        }
                    }
                    Spacer()
                }
                .padding(.vertical, AppConfiguration.UI.mediumPadding)
            } else {
                SkillCountersView(skillCounts: skillCounts)
            }
        }
        .sheet(isPresented: $showAbbreviationLegend) {
            TickerHelpView()
        }
    }
}

// MARK: - Probability Component

struct ProbabilityCard: View {
    let probability: Double  // 0.0 to 1.0
    let skillsTracked: Int  // Number of skills with performance data
    var onStartPractice: (() -> Void)?

    init(probability: Double, skillsTracked: Int = 0, onStartPractice: (() -> Void)? = nil) {
        self.probability = probability
        self.skillsTracked = skillsTracked
        self.onStartPractice = onStartPractice
    }

    private var hasInsufficientData: Bool {
        skillsTracked == 0
    }

    var body: some View {
        DashboardCard(title: "Team Hit Probability", icon: "percent") {
            if hasInsufficientData {
                // Empty state when no performance data
                HStack {
                    Spacer()
                    if let action = onStartPractice {
                        Button(action: action) {
                            VStack(spacing: AppConfiguration.UI.smallPadding) {
                                Image(systemName: "chart.line.uptrend.xyaxis.circle")
                                    .font(.largeTitle)
                                    .foregroundColor(.secondary.opacity(0.5))

                                Text("Run some practices to see hit probability")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                    .multilineTextAlignment(.center)

                                Label("Start Practice", systemImage: "play.fill")
                                    .font(.headline.weight(.bold))
                                    .padding(.vertical, AppConfiguration.UI.smallPadding)
                                    .padding(.horizontal, AppConfiguration.UI.mediumPadding)
                                    .background(AppConfiguration.Colors.success)
                                    .foregroundColor(.white)
                                    .cornerRadius(AppConfiguration.UI.cardCornerRadius)
                            }
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Start Practice to see hit probability")
                    } else {
                        VStack(spacing: AppConfiguration.UI.smallPadding) {
                            Image(systemName: "chart.line.uptrend.xyaxis.circle")
                                .font(.largeTitle)
                                .foregroundColor(.secondary.opacity(0.5))

                            Text("Run some practices to see hit probability")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                        }
                    }
                    Spacer()
                }
                .padding(.vertical, AppConfiguration.UI.mediumPadding)
            } else {
                HStack {
                    VStack(alignment: .leading) {
                        Text("Based on \(skillsTracked) tracked skill\(skillsTracked == 1 ? "" : "s")")
                            .font(.caption)
                            .foregroundColor(.secondary)

                        Text("\(Int(probability * 100))%")
                            .font(.system(size: 44, weight: .heavy, design: .rounded))
                            .foregroundColor(probabilityColor)
                    }
                    Spacer()

                    // Visual Circle
                    ZStack {
                        Circle()
                            .stroke(Color.secondary.opacity(0.2), lineWidth: 8)
                            .frame(width: 60, height: 60)

                        Circle()
                            .trim(from: 0, to: probability)
                            .stroke(probabilityColor, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                            .frame(width: 60, height: 60)
                            .rotationEffect(.degrees(-90))
                    }
                }
            }
        }
    }

    var probabilityColor: Color {
        if probability >= 0.9 { return .green }
        if probability >= 0.75 { return .yellow }
        return .red
    }
}
