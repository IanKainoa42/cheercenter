import SwiftUI

// MARK: - Generic Components

struct DashboardCard<Content: View, Action: View>: View {
    let title: String
    let icon: BrandIcon
    let action: Action
    let content: Content

    init(
        title: String, icon: BrandIcon, @ViewBuilder action: () -> Action,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.icon = icon
        self.action = action()
        self.content = content()
    }

    init(title: String, icon: BrandIcon, @ViewBuilder content: () -> Content)
    where Action == EmptyView {
        self.title = title
        self.icon = icon
        self.action = EmptyView()
        self.content = content()
    }

    init(title: String, icon: String, @ViewBuilder content: () -> Content)
    where Action == EmptyView {
        self.init(title: title, icon: .legacy(systemName: icon), content: content)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: AppConfiguration.UI.listSpacing) {
            HStack {
                Label {
                    Text(title)
                        .font(.headline)
                        .foregroundColor(.secondary)
                } icon: {
                    BrandIconView(icon: icon, size: 18)
                }
                Spacer()
                action
            }
            content
        }
        .padding(AppConfiguration.UI.cardPadding)
        .background(AppConfiguration.Colors.secondaryBackground)
        .cornerRadius(AppConfiguration.UI.mediumCornerRadius)
        .shadow(
            color: AppConfiguration.UI.Shadow.color,
            radius: AppConfiguration.UI.Shadow.radius,
            x: AppConfiguration.UI.Shadow.x,
            y: AppConfiguration.UI.Shadow.y
        )
    }
}

// MARK: - Stats Components

struct StatCard: View {
    let title: String
    let value: String
    let subtitle: String?
    let icon: BrandIcon?

    var body: some View {
        VStack(alignment: .leading, spacing: AppConfiguration.UI.smallPadding) {
            HStack {
                Text(title)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .fontWeight(.medium)
                Spacer()
                if let icon = icon {
                    BrandIconView(icon: icon, size: 16)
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
        DashboardCard(title: "Team Stats", icon: .teamStats) {
            VStack(spacing: AppConfiguration.UI.listSpacing) {
                // Row 1: Streak & Run-Throughs
                HStack(spacing: AppConfiguration.UI.listSpacing) {
                    StatCard(
                        title: "Hit Streak",
                        value: "\(hitStreak)",
                        subtitle: "Sessions",
                        icon: .hitStreak
                    )

                    StatCard(
                        title: "Run-Throughs",
                        value: "\(runThroughsLast7Days)",
                        subtitle: "Last 7 Days",
                        icon: .recentActivity
                    )
                }

                // Row 2: Hit % & Deductions
                HStack(spacing: AppConfiguration.UI.listSpacing) {
                    StatCard(
                        title: "Hit %",
                        value: String(format: "%.1f%%", hitPercentage * 100),
                        subtitle: "\(skillsHit)/\(skillsThrown) Skills",
                        icon: .hitRate
                    )

                    StatCard(
                        title: "Deductions",
                        value: String(format: "%.2f", totalDeductions),
                        subtitle: "Season Total",
                        icon: .deductions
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
        DashboardCard(title: "Competition", icon: .competition) {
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
                                .foregroundColor(AppConfiguration.Colors.primary)
                            Text("Days")
                                .font(.caption)
                                .fontWeight(.bold)
                                .foregroundColor(AppConfiguration.Colors.secondary)
                        }
                    }

                    if let date = competition.date {
                        HStack(spacing: AppConfiguration.UI.smallPadding) {
                            BrandIconView(icon: .calendar, size: 14)
                            Text(date.formatted(date: .long, time: .omitted))
                        }
                        .font(.caption)
                        .foregroundColor(.secondary)
                    }
                }
            } else {
                CompactEmptyStateView(
                    message: "No upcoming competitions",
                    systemImage: "trophy.circle"
                ) {
                    if let onAddCompetition {
                        Button(action: onAddCompetition) {
                            Label {
                                Text("Schedule Competition")
                            } icon: {
                                BrandIconView(icon: .calendar, size: 16)
                            }
                                .font(.subheadline.weight(.medium))
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(AppConfiguration.Colors.primary)
                        .padding(.top, AppConfiguration.UI.smallPadding)
                    }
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
        DashboardCard(title: "Routine Composition", icon: .document, action: {
            GlossaryHelpButton(isPresented: $showAbbreviationLegend)
        }) {
            if skillCounts.isEmpty {
                CompactEmptyStateView(
                    message: "No routine data available",
                    systemImage: "doc.text.magnifyingglass"
                ) {
                    if let onGoToRoutine {
                        Button(action: onGoToRoutine) {
                            Label {
                                Text("Build Routine")
                            } icon: {
                                BrandIconView(icon: .routine, size: 16)
                            }
                                .font(.subheadline.weight(.medium))
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(AppConfiguration.Colors.warning)
                        .padding(.top, AppConfiguration.UI.smallPadding)
                    }
                }
                .padding(.vertical, AppConfiguration.UI.mediumPadding)
            } else {
                SkillCountersView(skillCounts: skillCounts)
            }
        }
        .sheet(isPresented: $showAbbreviationLegend) {
            GlossaryView()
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
        DashboardCard(title: "Team Hit Probability", icon: .hitRate) {
            if hasInsufficientData {
                // Empty state when no performance data
                HStack {
                    Spacer()
                    if let action = onStartPractice {
                        Button(action: action) {
                            VStack(spacing: AppConfiguration.UI.smallPadding) {
                                BrandIconView(icon: .chart, size: 44, tint: BrandTheme.ColorToken.mute)

                                Text("Log run-thrus to see hit probability")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                    .multilineTextAlignment(.center)

                                Label {
                                    Text("Start Run-Thru")
                                        .font(.headline.weight(.bold))
                                } icon: {
                                    BrandIconView(
                                        icon: .play, size: 18, tint: BrandIconColor.onBrandFill)
                                }
                                    .padding(.vertical, AppConfiguration.UI.smallPadding)
                                    .padding(.horizontal, AppConfiguration.UI.mediumPadding)
                                    .background(AppConfiguration.Colors.primary)
                                    .foregroundColor(BrandIconColor.onBrandFill)
                                    .cornerRadius(AppConfiguration.UI.cardCornerRadius)
                            }
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Start Run-Thru to see hit probability")
                    } else {
                        VStack(spacing: AppConfiguration.UI.smallPadding) {
                            BrandIconView(icon: .chart, size: 44, tint: BrandIconColor.token.opacity(0.35))

                            Text("Log run-thrus to see hit probability")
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
        AppConfiguration.Performance.tierColor(forHitRate: probability)
    }
}
