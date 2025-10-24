//
//  PracticeSessionDetailView.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import CoreData
import SwiftUI

struct PracticeSessionDetailView: View {
    // The session is now observed directly from the environment's ViewModel.
    
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var skillViewModel: SkillViewModel
    @EnvironmentObject var stuntGroupViewModel: StuntGroupViewModel
    @EnvironmentObject var practiceSessionViewModel: PracticeTrackerViewModel

    @State private var selectedSkillForAssignment: Skill?
    @State private var showingAssignmentSheet = false

    var body: some View {
        NavigationStack {
            // Only show content if a session is selected in the ViewModel.
            if let session = practiceSessionViewModel.selectedSession {
                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        SessionSummaryView(
                            totals: practiceSessionViewModel.detailTotals,
                            skillSummaries: practiceSessionViewModel.detailSkillSummaries,
                            focus: session.focus,
                            notes: session.notes
                        )
                        RunThroughExplanationView()
                        SkillsGroupsView(
                            groupedSkills: practiceSessionViewModel.detailGroupedSkills.map { ($0.name, $0.skills) },
                            performances: practiceSessionViewModel.performances(for:),
                            saveAction: practiceSessionViewModel.saveChanges,
                            selectedSkillForAssignment: $selectedSkillForAssignment,
                            showingAssignmentSheet: $showingAssignmentSheet
                        )
    
                        if !practiceSessionViewModel.archivedPerformances.isEmpty {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("Archived Skills")
                                    .font(.title3.weight(.semibold))
                                ForEach(practiceSessionViewModel.archivedPerformances, id: \.objectID) { performance in
                                    PerformanceRow(
                                        performance: performance,
                                        saveAction: practiceSessionViewModel.saveChanges,
                                        label: performance.displaySkillName
                                    )
                                }
                            }
                            .padding()
                            .background(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(Color.gray.opacity(0.2))
                            )
                        }
                    }
                    .padding()
                }
                .navigationTitle("Run-thru Details")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Close") { dismiss() }.keyboardShortcut(.cancelAction)
                    }
    
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button("Sync assignments") {
                            Task {
                                if let sessionToSeed = practiceSessionViewModel.selectedSession {
                                    await practiceSessionViewModel.seedPerformances(for: sessionToSeed)
                                }
                            }
                        }
                    }
                }
                .task {
                    // This task runs when the view appears and is automatically cancelled on disappear.
                    await practiceSessionViewModel.loadDataForDetailView(seedIfEmpty: true)
                }
                .onChange(of: showingAssignmentSheet) { newValue in
                    if !newValue {
                        Task { await practiceSessionViewModel.refreshDataForDetailView() }
                    }
                }
                .sheet(isPresented: $showingAssignmentSheet) {
                    if let skill = selectedSkillForAssignment {
                        SkillAssignmentView(skill: skill)
                            .environmentObject(skillViewModel)
                            .environmentObject(stuntGroupViewModel)
                    } else {
                        Text("No skill selected")
                            .padding()
                    }
                }
            } else {
                Text("No session selected.")
                    .font(.headline)
                    .foregroundColor(.secondary)
            }
        }
    }

}
