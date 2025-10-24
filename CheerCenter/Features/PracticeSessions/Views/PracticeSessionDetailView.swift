//
//  PracticeSessionDetailView.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import CoreData
import SwiftUI

struct PracticeSessionDetailView: View {
    @ObservedObject var session: PracticeSession
    
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var skillViewModel: SkillViewModel
    @EnvironmentObject var stuntGroupViewModel: StuntGroupViewModel
    @EnvironmentObject var practiceSessionViewModel: PracticeTrackerViewModel

    @State private var selectedSkillForAssignment: Skill?
    @State private var showingAssignmentSheet = false

    private var sessionRecords: [SkillPerformanceRecord] {
        practiceSessionViewModel.detailAnalyticsCache.records
    }

    private var totals: PracticeAnalytics.Totals {
        practiceSessionViewModel.detailAnalyticsCache.totals ?? PracticeAnalytics.Totals(attempts: 0, totalDeduction: 0, majorFaults: 0, hitRate: 0, averageDeduction: 0, notAttempted: 0)
    }

    private var skillSummaries: [PracticeAnalytics.SkillSummary] {
        practiceSessionViewModel.detailAnalyticsCache.skillSummaries
    }

    private var archivedPerformances: [SkillPerformance] {
        (CoreDataSafetyUtils.safeGetObjects(session.performances, as: SkillPerformance.self) ?? [])
            .filter { $0.skill == nil }
            .sorted { $0.displaySkillName < $1.displaySkillName }
    }

    init(session: PracticeSession) {
        self.session = session
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    SessionSummaryView(
                        totals: totals,
                        skillSummaries: skillSummaries,
                        focus: session.focus,
                        notes: session.notes
                    )
                    RunThroughExplanationView()
                    SkillsGroupsView(
                        groupedSkills: practiceSessionViewModel.detailGroupedSkills.map { ($0.name, $0.skills) },
                        performances: performances,
                        saveAction: saveChanges,
                        selectedSkillForAssignment: $selectedSkillForAssignment,
                        showingAssignmentSheet: $showingAssignmentSheet
                    )

                    if !archivedPerformances.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Archived Skills")
                                .font(.title3.weight(.semibold))
                            ForEach(archivedPerformances, id: \.objectID) { performance in
                                PerformanceRow(
                                    performance: performance,
                                    saveAction: saveChanges,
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
                    Button("Close") { dismiss() }
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Sync assignments") {
                        Task {
                            await practiceSessionViewModel.seedPerformances(for: session, context: viewContext)
                        }
                    }
                }
            }
            .task {
                // This task runs when the view appears and is automatically cancelled on disappear.
                if (CoreDataSafetyUtils.safeGetObjects(session.performances, as: SkillPerformance.self))?.isEmpty ?? true {
                    Task { await practiceSessionViewModel.seedPerformances(for: session, context: viewContext) }
                }
                practiceSessionViewModel.loadDataForDetailView()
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
        }
    }


    private func performances(for skill: Skill) -> [SkillPerformance] {
        guard let rawPerformances = CoreDataSafetyUtils.safeGetObjects(session.performances, as: SkillPerformance.self) else { return [] }
        return rawPerformances
            .filter { $0.skill?.objectID == skill.objectID }
            .sorted { lhs, rhs in
                lhs.displayAthleteName < rhs.displayAthleteName
            }
    }
    
    private func saveChanges() {
        guard viewContext.hasChanges else { return }
        do {
            try viewContext.save()
        } catch {
            print("Failed to save practice session detail: \(error)")
        }
    }
}
