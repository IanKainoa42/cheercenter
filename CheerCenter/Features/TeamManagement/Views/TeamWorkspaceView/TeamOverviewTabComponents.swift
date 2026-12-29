import CheerRulesKit
import SwiftUI

// MARK: - Team Header Section

/// A model to represent the data for a single statistic card in the team header.
private struct TeamStat: Identifiable {
    let id = UUID()
    let title: String
    let value: String
    let icon: String
    let color: Color
}

// MARK: - Team Header Section

struct TeamHeaderSection: View {
    let team: Team
    let score: RoutineScore?
    @State private var athleteCount: Int = 0
    @State private var sessionCount: Int = 0

    @Environment(\.managedObjectContext) private var viewContext

    init(team: Team, score: RoutineScore? = nil) {
        self.team = team
        self.score = score
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Spacer()
                LevelBadge(level: Int(team.level))
            }

            // Use a flexible grid to accommodate more stats gracefully
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 100))], spacing: 16) {
                ForEach(stats) { stat in
                    TeamStatCard(
                        title: stat.title,
                        value: stat.value,
                        icon: stat.icon,
                        color: stat.color
                    )
                }
            }
        }
        .padding()
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: AppConfiguration.UI.largeCornerRadius, style: .continuous))
        .onAppear {
            loadCounts()
        }
    }

    /// A computed property that generates the data for the stat cards.
    private var stats: [TeamStat] {
        let rosteredAthletes = team.rosteredAthleteCount
        var allStats: [TeamStat] = [
            TeamStat(
                title: "Athletes",
                value: "\(athleteCount)",
                icon: "person.3.fill",
                color: AppConfiguration.Colors.primary
            ),
            TeamStat(
                title: "Run-throughs",
                value: "\(sessionCount)",
                icon: "chart.bar.doc.horizontal.fill",
                color: AppConfiguration.Colors.info
            ),
        ]

        if athleteCount != rosteredAthletes {
            allStats.append(
                TeamStat(
                    title: "Rostered",
                    value: "\(rosteredAthletes)",
                    icon: "person.fill.checkmark",
                    color: AppConfiguration.Colors.secondary
                )
            )
        }

        // Routine Status
        allStats.append(
            TeamStat(
                title: "Routine",
                value: team.routine != nil ? "Created" : "None",
                icon: "list.bullet.rectangle.fill",
                color: team.routine != nil
                    ? AppConfiguration.Performance.perfectColor : AppConfiguration.Colors.secondary
            )
        )

        // Difficulty Score Badge
        if let score = score {
            allStats.append(
                TeamStat(
                    title: "Difficulty",
                    value: String(format: "%.1f / %.1f", score.totalScore, score.maxPossibleScore),
                    icon: "star.fill",
                    color: AppConfiguration.Colors.info
                )
            )
        }

        // Add Tier if it exists
        if let tier = team.tier, !tier.isEmpty {
            allStats.append(
                TeamStat(
                    title: "Tier",
                    value: tier,
                    icon: "rosette",
                    color: AppConfiguration.Colors.info
                ))
        }

        // Add Division if it exists
        if let division = team.division, !division.isEmpty {
            allStats.append(
                TeamStat(
                    title: "Division",
                    value: division,
                    icon: "shield.lefthalf.filled",
                    color: AppConfiguration.Colors.info
                ))
        }

        return allStats
    }

    private func loadCounts() {
        Task {
            let service = BaseCoreDataService(context: viewContext)
            do {
                let athletes = try await service.countForTeam(entityName: "Athlete", team: team)
                let sessions = try await service.countForTeam(
                    entityName: "PracticeSession", team: team)

                self.athleteCount = max(athletes, team.plannedAthleteCount)
                self.sessionCount = sessions
            } catch {
                AppLogger.error(
                    "Failed to load team counts: \(error.localizedDescription)", category: .coreData
                )
            }
        }
    }
}

// MARK: - Quick Actions Section

struct QuickActionsSection: View {
    let team: Team
    @ObservedObject private var workspaceViewModel: TeamWorkspaceViewModel

    init(team: Team, workspaceViewModel: TeamWorkspaceViewModel) {
        self.team = team
        self._workspaceViewModel = ObservedObject(wrappedValue: workspaceViewModel)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Quick Actions")
                .font(.headline)
                .padding(.horizontal)
            LazyVGrid(
                columns: [
                    GridItem(.flexible()),
                    GridItem(.flexible()),
                ], spacing: 12
            ) {
                // Edit Team
                Button(action: {
                    workspaceViewModel.activeSheet = .editTeam(team)
                }) {
                    QuickActionCardContent(
                        title: "Edit Team",
                        icon: "pencil",
                        color: AppConfiguration.Colors.info,
                        isEnabled: true
                    )
                }
                .buttonStyle(PlainButtonStyle())

                // Start Run-Thru
                Button(action: {
                    workspaceViewModel.selectedTab = .practice
                    workspaceViewModel.practiceTrackerViewModel.prepareForNewSession()
                }) {
                    QuickActionCardContent(
                        title: "Start Run-Thru",
                        icon: "play.fill",
                        color: AppConfiguration.Colors.primary,
                        isEnabled: true
                    )
                }
                .buttonStyle(PlainButtonStyle())

                // Open Add Athlete Sheet
                Button(action: {
                    workspaceViewModel.activeSheet = .addAthlete
                }) {
                    QuickActionCardContent(
                        title: "Add Athletes",
                        icon: "person.badge.plus",
                        color: AppConfiguration.Colors.primary,
                        isEnabled: true
                    )
                }
                .buttonStyle(PlainButtonStyle())

                // Switch to Difficulty Tab
                Button(action: {
                    workspaceViewModel.selectedTab = .scoresheet
                }) {
                    QuickActionCardContent(
                        title: "Difficulty",
                        icon: "checklist",
                        color: AppConfiguration.Colors.info,
                        isEnabled: team.routine != nil
                    )
                }
                .buttonStyle(PlainButtonStyle())
            }
            .padding(.horizontal)
        }
    }
}
