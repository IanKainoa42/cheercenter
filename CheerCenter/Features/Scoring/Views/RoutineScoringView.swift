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
    @EnvironmentObject var appState: AppStateManager
    @State private var currentTeamID: NSManagedObjectID?
    
    private var teamSize: Int {
        appState.selectedTeam?.athletes?.count ?? team.athletes?.count ?? 12
    }
    
    var body: some View {
        if scoringEngine.isInitialized {
            ScrollView {
                VStack(spacing: 20) {
                    // Overall Score Summary (Compact)
                    if let score = scoringEngine.currentScore {
                        CompactScoreSummary(score: score)
                    }
                    
                    // Coaching Guidance
                    CoachingGuidanceView(guidance: scoringEngine.scoringGuidance)
                }
                .padding()
                .environmentObject(scoringEngine)
            }
            .navigationTitle("Routine Scoring")
            .task {
                // Initial load and whenever the view appears
                refreshScoringForCurrentTeam()
            }
            .task(id: team.objectID) {
                // Recompute when the injected team changes
                refreshScoringForCurrentTeam()
            }
            .task(id: appState.selectedTeam?.objectID) {
                // Recompute when the selected team changes
                refreshScoringForCurrentTeam()
            }
            .refreshable {
                refreshScoringForCurrentTeam()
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
    
    private func refreshScoringForCurrentTeam() {
        // Use the currently selected team from the app state to ensure consistency
        guard let currentTeam = appState.selectedTeam else {
            return
        }
        
        // Only refresh if the team has actually changed
        if currentTeamID != currentTeam.objectID {
            currentTeamID = currentTeam.objectID
            scoringEngine.scoreRoutine(for: currentTeam)
        }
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
