import CoreData
import SwiftUI

// MARK: - Reusable Quick Action Card

/// A reusable navigation card for quick actions.
/// It wraps the card content in a `NavigationLink` if enabled,
/// otherwise it displays a disabled state.
struct QuickActionCard<Destination: View>: View {
    let title: String
    let icon: String
    let color: Color
    let destination: Destination
    let isEnabled: Bool

    var body: some View {
        if isEnabled {
            NavigationLink(destination: destination) {
                QuickActionCardContent(title: title, icon: icon, color: color, isEnabled: true)
            }
            .buttonStyle(PlainButtonStyle())
        } else {
            // If not enabled, just show the content without the link
            QuickActionCardContent(title: title, icon: icon, color: color, isEnabled: false)
        }
    }
}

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
    let athleteCount: Int
    let sessionCount: Int
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .firstTextBaseline) {
                Text(team.name ?? "Unnamed Team")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                Spacer()
                LevelBadge(level: Int(team.level))
            }
            HStack(spacing: 20) {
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
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color.gray.opacity(0.1))
        )
    }

    /// A computed property that generates the data for the stat cards.
    private var stats: [TeamStat] {
        [
            TeamStat(
                title: "Athletes",
                value: "\(athleteCount)",
                icon: "person.3.fill",
                color: .blue
            ),
            TeamStat(
                title: "Practice Sessions",
                value: "\(sessionCount)",
                icon: "chart.bar.doc.horizontal.fill",
                color: .green
            ),
            TeamStat(
                title: "Routine",
                value: team.routine != nil ? "Created" : "None",
                icon: "list.bullet.rectangle.fill",
                color: team.routine != nil ? .orange : .gray
            )
        ]
    }
}

// MARK: - Quick Actions Section

struct QuickActionsSection: View {
    let team: Team
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Quick Actions")
                .font(.headline)
                .padding(.horizontal)
            LazyVGrid(columns: [
                GridItem(.flexible()),
                GridItem(.flexible()),
            ], spacing: 12) {
                QuickActionCard(
                    title: "Team Details",
                    icon: "info.circle",
                    color: .indigo,
                    destination: TeamDetailsView(team: team),
                    isEnabled: true
                )
                
                QuickActionCard(
                    title: "Practice Tracker",
                    icon: "chart.bar.doc.horizontal",
                    color: .green,
                    destination: PracticeTrackerView(),
                    isEnabled: true
                )
                
                QuickActionCard(
                    title: "Add Athletes",
                    icon: "person.badge.plus",
                    color: .blue,
                    destination: AddAthleteView(team: team),
                    isEnabled: true
                )
                
                QuickActionCard(
                    title: "Routine Scoring",
                    icon: "star.circle",
                    color: .purple,
                    destination: RoutineScoringView(team: team),
                    isEnabled: team.routine != nil
                )
            }
            .padding(.horizontal)
        }
    }
}