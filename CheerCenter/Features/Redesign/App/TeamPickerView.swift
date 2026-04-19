import SwiftUI
import CoreData

struct TeamPickerView: View {
    @Environment(\.teamContext) private var teamManager
    @State private var teams: [Team] = []
    @State private var showCreateTeam = false
    @State private var newTeamName = ""
    @State private var newTeamLevel: Int16 = 3

    var body: some View {
        ZStack {
            RedesignColors.background
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // Header
                VStack(spacing: 8) {
                    Image(systemName: "star.circle.fill")
                        .font(.system(size: 52))
                        .foregroundColor(RedesignColors.stunts)
                        .padding(.top, 48)

                    Text("CheerCenter")
                        .font(.system(size: 32, weight: .bold, design: .rounded))
                        .foregroundColor(RedesignColors.textPrimary)

                    Text(teams.isEmpty ? "Create your first team to get started" : "Select a team to get started")
                        .font(.system(size: 15))
                        .foregroundColor(RedesignColors.textSecondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.bottom, 36)

                // Team list or empty state
                if teams.isEmpty {
                    Spacer()
                    emptyStateView
                    Spacer()
                } else {
                    ScrollView {
                        LazyVStack(spacing: 12) {
                            ForEach(teams, id: \.objectID) { team in
                                TeamPickerCard(team: team) {
                                    teamManager.setTeam(team)
                                }
                            }
                        }
                        .padding(.horizontal, 20)
                    }
                }

                // Create New Team button
                Button {
                    newTeamName = ""
                    newTeamLevel = 3
                    showCreateTeam = true
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 18))
                            .accessibilityHidden(true)
                        Text("Create New Team")
                            .font(.system(size: 16, weight: .semibold))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(RedesignColors.stunts)
                    .foregroundColor(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 36)
                .padding(.top, teams.isEmpty ? 0 : 16)
            }
        }
        .onAppear {
            fetchTeams()
        }
        .alert("Create New Team", isPresented: $showCreateTeam) {
            TextField("Team name", text: $newTeamName)
                .textInputAutocapitalization(.words)
            Picker("Level", selection: $newTeamLevel) {
                ForEach(1...7, id: \.self) { level in
                    Text("Level \(level)").tag(Int16(level))
                }
            }
            Button("Cancel", role: .cancel) {}
            Button("Create") {
                createAndSelectTeam()
            }
            .disabled(newTeamName.trimmingCharacters(in: .whitespaces).isEmpty)
        } message: {
            Text("Enter a name and select a level for your team.")
        }
    }

    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Image(systemName: "person.3")
                .font(.system(size: 44))
                .foregroundColor(RedesignColors.textTertiary)
            Text("No teams yet")
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(RedesignColors.textSecondary)
            Text("Tap Create New Team below to add your first team.")
                .font(.system(size: 14))
                .foregroundColor(RedesignColors.textTertiary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
        }
    }

    private func fetchTeams() {
        let request = NSFetchRequest<Team>(entityName: "Team")
        request.sortDescriptors = [NSSortDescriptor(key: "name", ascending: true)]
        do {
            let context = DependencyContainer.shared.coreDataService.context
            teams = try context.fetch(request)
        } catch {
            AppLogger.error("TeamPickerView: failed to fetch teams: \(error.localizedDescription)", category: .coreData)
        }
    }

    private func createAndSelectTeam() {
        let trimmed = newTeamName.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        do {
            let team = try DependencyContainer.shared.teamService.createTeam(
                name: trimmed,
                level: newTeamLevel,
                division: nil
            )
            fetchTeams()
            teamManager.setTeam(team)
        } catch {
            AppLogger.error("TeamPickerView: failed to create team: \(error.localizedDescription)", category: .business)
        }
    }
}

// MARK: - Team Card

private struct TeamPickerCard: View {
    let team: Team
    let onSelect: () -> Void

    var athleteCount: Int {
        team.athletes?.count ?? 0
    }

    var body: some View {
        Button(action: onSelect) {
            HStack(spacing: 14) {
                // Icon
                ZStack {
                    Circle()
                        .fill(RedesignColors.stunts.opacity(0.18))
                        .frame(width: 46, height: 46)
                    Image(systemName: "person.3.fill")
                        .font(.system(size: 18))
                        .foregroundColor(RedesignColors.stunts)
                }

                // Details
                VStack(alignment: .leading, spacing: 4) {
                    Text(team.name ?? "Unnamed Team")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(RedesignColors.textPrimary)

                    HStack(spacing: 8) {
                        Text("Level \(team.level)")
                            .font(.system(size: 13))
                            .foregroundColor(RedesignColors.stunts)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 2)
                            .background(RedesignColors.stunts.opacity(0.15))
                            .clipShape(Capsule())

                        if athleteCount > 0 {
                            Text("\(athleteCount) athlete\(athleteCount == 1 ? "" : "s")")
                                .font(.system(size: 13))
                                .foregroundColor(RedesignColors.textSecondary)
                        }
                    }
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(RedesignColors.textTertiary)
            }
            .padding(16)
            .background(RedesignColors.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}
