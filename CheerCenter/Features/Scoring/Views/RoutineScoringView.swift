//
//  RoutineScoringView.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import CoreData
import Foundation
import SwiftUI

struct RoutineScoringView: View {
    let team: Team
    @StateObject private var scoringEngine = RoutineScoringEngine()
    @Environment(\.colorScheme) var colorScheme
    @State private var currentTeamID: NSManagedObjectID?
    @Environment(\.dismiss) private var dismiss
    @State private var difficultySnapshots: [RoutineDifficultySnapshot] = []
    @State private var difficultyLastSynced: Date?

    private var teamSize: Int {
        team.athletes?.count ?? 12
    }

    var body: some View {
        if scoringEngine.isInitialized {
            ScrollView {
                VStack(spacing: 20) {
                    // Overall Score Summary (Compact)
                    if let score = scoringEngine.currentScore {
                        CompactScoreSummary(score: score)
                        CategoryBreakdownView(score: score, teamSize: teamSize)
                    }

                    RoutineDifficultyRundownView(
                        snapshots: difficultySnapshots,
                        lastSynced: difficultyLastSynced
                    )

                    // Coaching Guidance
                    CoachingGuidanceView(guidance: scoringEngine.scoringGuidance)
                }
                .padding()
                .environmentObject(scoringEngine)
            }
            .navigationTitle("Routine Scoring")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
            .task {
                // Initial load and whenever the view appears
                refreshScoringForCurrentTeam()
            }
            .task(id: team.objectID) {
                // Recompute when the injected team changes
                refreshScoringForCurrentTeam(force: true)
            }
            .refreshable {
                refreshScoringForCurrentTeam(force: true)
            }
        } else {
            VStack(spacing: 20) {
                ProgressView()
                    .scaleEffect(1.5)

                Text("Loading scoring engine...")
                    .font(.headline)
                    .foregroundColor(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .navigationTitle("Routine Scoring")
        }
    }

    private func refreshScoringForCurrentTeam(force: Bool = false) {
        // Use the injected team directly
        let currentTeam = team

        // Only refresh the scoring engine if the team has actually changed or a force-refresh was requested
        if currentTeamID != currentTeam.objectID || force {
            currentTeamID = currentTeam.objectID
            scoringEngine.scoreRoutine(for: currentTeam)
        }

        loadDifficultySummary(for: currentTeam)
    }

    private func loadDifficultySummary(for team: Team) {
        let identifier = RoutineScriptViewModel.identifier(for: team)
        let store = RoutineScriptStore.shared
        let plans = store.loadDifficultyCategories(for: identifier)
        let resolvedPlans = plans.isEmpty ? UnitedDifficultyTemplate.defaultCategories() : plans
        difficultySnapshots = RoutineDifficultySnapshotBuilder.build(from: resolvedPlans)
        difficultyLastSynced = Date()
    }
}

#Preview {
    let context = PersistenceController.shared.container.viewContext
    let team = Team(context: context)
    team.id = UUID()
    team.name = "Sample Team"
    team.createdDate = Date()
    return RoutineScoringView(team: team)
}
