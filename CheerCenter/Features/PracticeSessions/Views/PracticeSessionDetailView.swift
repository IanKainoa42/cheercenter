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

    /// Encapsulates all state related to analytics to simplify management.
    private struct AnalyticsCache {
        var records: [SkillPerformanceRecord] = []
        var totals: PracticeAnalytics.Totals?
        var skillSummaries: [PracticeAnalytics.SkillSummary] = []
        var isLoading = false
    }
    
    @State private var analyticsCache = AnalyticsCache()
    
    // Task cancellation for async operations
    @State private var analyticsTask: Task<Void, Never>?
    
    private var sessionRecords: [SkillPerformanceRecord] {
        analyticsCache.records
    }

    private var totals: PracticeAnalytics.Totals {
        analyticsCache.totals ?? PracticeAnalytics.Totals(attempts: 0, totalDeduction: 0, majorFaults: 0, hitRate: 0, averageDeduction: 0, notAttempted: 0)
    }

    private var skillSummaries: [PracticeAnalytics.SkillSummary] {
        analyticsCache.skillSummaries
    }

    @State private var groupedSkills: [(name: String, skills: [Skill])] = []

    private var archivedPerformances: [SkillPerformance] {
        (CoreDataSafetyUtils.safeGetObjects(session.performances, as: SkillPerformance.self) ?? [])
            .filter { $0.skill == nil }
            .sorted { $0.displaySkillName < $1.displaySkillName }
    }

    init(session: PracticeSession) {
        self.session = session
    }
    
    private func loadAnalyticsAsync() {
        guard !analyticsCache.isLoading else { return }
        analyticsCache.isLoading = true
        
        // Cancel any existing task
        analyticsTask?.cancel()
        
        analyticsTask = Task {
            // Use memory-optimized processing for better performance
            let records = await MemoryOptimizer.processInChunksAsync(
                [session],
                chunkSize: 1
            ) { chunk in
                chunk.compactMap { $0.performanceRecords() }
            }
            
            let flattenedRecords = records.flatMap { $0 }
            let totals = PracticeAnalytics.totals(for: flattenedRecords)
            let summaries = await MemoryOptimizer.processInChunksAsync(
                flattenedRecords,
                chunkSize: 50
            ) { chunk in
                PracticeAnalytics.summariesBySkill(for: chunk)
            }
            .compactMap { $0 }
            
            // Check if task was cancelled before updating UI
            guard !Task.isCancelled else { return }
            
            await MainActor.run {
                self.analyticsCache.records = flattenedRecords
                self.analyticsCache.totals = totals
                self.analyticsCache.skillSummaries = summaries
                self.analyticsCache.isLoading = false
            }
        }
    }

    private func buildGroupedSkills() -> [(name: String, skills: [Skill])] {
        guard let routine = session.routine ?? session.team?.routine,
              let rawSkills = CoreDataSafetyUtils.safeGetObjects(routine.skills, as: Skill.self) else {
            return []
        }
        
        let sorted = rawSkills.sorted { lhs, rhs in
            if lhs.sectionOrder != rhs.sectionOrder {
                return lhs.sectionOrder < rhs.sectionOrder
            }
            let leftName = (lhs.sectionName ?? lhs.name ?? "").lowercased()
            let rightName = (rhs.sectionName ?? rhs.name ?? "").lowercased()
            if leftName == rightName {
                return (lhs.name ?? "") < (rhs.name ?? "")
            }
            return leftName < rightName
        }

        let groups = Dictionary(grouping: sorted) { skill in
            skill.sectionName ?? "Unassigned"
        }

        return groups.map { key, value in
            (name: key, skills: value.sorted { ($0.name ?? "") < ($1.name ?? "") })
        }
        .sorted { lhs, rhs in
            if lhs.skills.first?.sectionOrder != rhs.skills.first?.sectionOrder {
                return (lhs.skills.first?.sectionOrder ?? 0) < (rhs.skills.first?.sectionOrder ?? 0)
            }
            return lhs.name < rhs.name
        }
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
                        groupedSkills: groupedSkills,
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
            .onAppear {
                // Only seed if there are no performances yet (fresh session)
                if (CoreDataSafetyUtils.safeGetObjects(session.performances, as: SkillPerformance.self))?.isEmpty ?? true {
                    Task {
                        await practiceSessionViewModel.seedPerformances(for: session, context: viewContext)
                    }
                }
                groupedSkills = buildGroupedSkills()
                loadAnalyticsAsync()
            }
            .onDisappear {
                analyticsTask?.cancel()
                analyticsTask = nil
            }
            .onChange(of: showingAssignmentSheet) { newValue in
                if !newValue {
                    Task {
                        await practiceSessionViewModel.seedPerformances(for: session, context: viewContext)
                    }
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
