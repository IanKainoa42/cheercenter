//
//  RoutineScoringView.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import CheerRulesKit
import CoreData
import Foundation
import SwiftUI

struct RoutineScoringView: View {
    let team: Team
    @StateObject private var scoringEngine = RoutineScoringEngine()
    @Environment(\.colorScheme) var colorScheme
    @State private var currentTeamUUID: UUID?
    @Environment(\.dismiss) private var dismiss
    @State private var difficultySnapshots: [RoutineDifficultySnapshot] = []
    @State private var difficultyLastSynced: Date?
    @State private var viewMode: ScoringViewMode = .overview
    @State private var showingLegend = false
    var isPresentedAsSheet: Bool = false

    private var teamSize: Int {
        max(team.effectiveAthleteCount, 12)
    }

    var body: some View {
        if scoringEngine.isInitialized {
            VStack(spacing: 0) {
                // Context banner to differentiate from Practice/Run-Thru views
                HStack(spacing: 8) {
                    Image(systemName: "star.circle.fill")
                        .font(.subheadline)
                    Text("Difficulty Scoresheet")
                        .font(.subheadline.weight(.semibold))
                    Spacer()
                    Text("Based on routine structure")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Button {
                        showingLegend = true
                    } label: {
                        Image(systemName: "info.circle")
                            .font(.subheadline)
                    }
                    .accessibilityLabel("Status Legend")
                }
                .padding(.horizontal)
                .padding(.vertical, 8)
                .background(AppConfiguration.Colors.accent.opacity(0.12))

                Picker("View Mode", selection: $viewMode) {
                    Text("Overview").tag(ScoringViewMode.overview)
                    Text("By Section").tag(ScoringViewMode.sections)
                }
                .pickerStyle(.segmented)
                .padding()

                if viewMode == .overview {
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
                    }
                } else {
                    SectionBreakdownView(team: team)
                }
            }
            .environmentObject(scoringEngine)
            .navigationTitle("Scoresheet")
            .toolbar {
                if isPresentedAsSheet {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") {
                            dismiss()
                        }
                        .fontWeight(.bold)
                    }
                }
            }
            .sheet(isPresented: $showingLegend) {
                NavigationStack {
                    ScrollView {
                        PerformanceStatusLegendView(showAllStatuses: true)
                            .padding()
                    }
                    .navigationTitle("Status Legend")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Done") {
                                showingLegend = false
                            }
                            .fontWeight(.bold)
                        }
                    }
                }
                .presentationDetents([.medium, .large])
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
            LoadingStateView(message: "Loading scoring engine...", scale: 1.5)
        }
    }

    private func refreshScoringForCurrentTeam(force: Bool = false) {
        // Use the injected team directly
        let currentTeam = team

        // Only refresh the scoring engine if the team has actually changed or a force-refresh was requested
        if currentTeamUUID != currentTeam.id || force {
            currentTeamUUID = currentTeam.id
            scoringEngine.scoreRoutine(for: currentTeam)
        }

        loadDifficultySummary(for: currentTeam)
    }

    private func loadDifficultySummary(for team: Team) {
        // 1. Load the template (or existing manual plan)
        let identifier = RoutineScriptViewModel.identifier(for: team)
        let store = RoutineScriptStore.shared
        let plans = store.loadDifficultyCategories(for: identifier)
        let basePlans = plans.isEmpty ? UnitedDifficultyTemplate.defaultCategories() : plans

        // 2. Fetch actual skills from Core Data
        let skills = team.routine?.skills?.allObjects as? [Skill] ?? []

        // 3. Populate the plans with actual skills
        let populatedPlans = populatePlans(basePlans, with: skills)

        // 4. Build snapshots
        difficultySnapshots = RoutineDifficultySnapshotBuilder.build(from: populatedPlans)
        difficultyLastSynced = Date()
    }

    private func populatePlans(_ plans: [RoutineDifficultyCategoryPlan], with skills: [Skill])
        -> [RoutineDifficultyCategoryPlan] {
        var updatedPlans = plans

        // Helper struct for aggregation
        struct AggregatedSkill {
            let name: String
            let difficulty: String
            let participantCount: Int
            let stuntGroupsCount: Int
        }

        for i in 0..<updatedPlans.count {
            var plan = updatedPlans[i]
            let categorySkills = skills.filter { skillMatchesCategory($0, category: plan.type) }

            // ⚡ Bolt: Single pass aggregation instead of Dictionary(grouping:) + filter + reduce
            var aggregatedData: [String: (participants: Int, groups: Int, first: Skill)] = [:]
            for skill in categorySkills {
                let name = skill.name ?? "Unknown Skill"
                var data = aggregatedData[name] ?? (participants: 0, groups: 0, first: skill)
                data.participants += skill.athletes?.count ?? 0
                data.groups += skill.stuntGroups?.count ?? 0
                aggregatedData[name] = data
            }
            let aggregatedSkills = aggregatedData.map { name, data in
                AggregatedSkill(name: name, difficulty: data.first.difficulty ?? "", participantCount: data.participants, stuntGroupsCount: data.groups)
            }

            // Sort skills by difficulty (descending) to fill elite slots first
            let sortedSkills = aggregatedSkills.sorted { s1, s2 in
                let d1 = s1.difficulty
                let d2 = s2.difficulty
                // Simple heuristic: Elite > Advanced > Level Appropriate
                if d1.contains("Elite") && !d2.contains("Elite") { return true }
                if d1.contains("Advanced") && !d2.contains("Advanced") && !d2.contains("Elite") {
                    return true
                }
                return false
            }

            // Fill Skill Slots
            if !plan.skillSlots.isEmpty {
                for j in 0..<plan.skillSlots.count {
                    if j < sortedSkills.count {
                        plan.skillSlots[j].skillName = sortedSkills[j].name
                    }
                }
            }

            // Fill Skill Groups
            if !plan.skillGroups.isEmpty {
                // For groups, we might want to list all skills or aggregate
                // Here we just map 1-to-1 for simplicity, or use the remaining skills
                let skillsToMap =
                    plan.skillSlots.isEmpty
                    ? sortedSkills : Array(sortedSkills.dropFirst(plan.skillSlots.count))

                for j in 0..<plan.skillGroups.count {
                    if j < skillsToMap.count {
                        let skill = skillsToMap[j]
                        plan.skillGroups[j].skillName = skill.name
                        // Estimate group count based on stunt groups or athletes
                        if skill.stuntGroupsCount > 0 {
                            plan.skillGroups[j].participantCount = skill.stuntGroupsCount
                        } else {
                            plan.skillGroups[j].participantCount = skill.participantCount
                        }
                    }
                }
            }

            // Update Participation Driver if needed
            if var driver = plan.participationDriver, let bestSkill = sortedSkills.first {
                driver.skillName = bestSkill.name
                plan.participationDriver = driver
            }

            updatedPlans[i] = plan
        }

        return updatedPlans
    }

    private func skillMatchesCategory(_ skill: Skill, category: RoutineDifficultyCategoryType)
        -> Bool {
        guard let skillCategory = skill.category?.name else { return false }

        switch category {
        case .stunts:
            return skillCategory.contains("Stunts")
        case .pyramid:
            return skillCategory.contains("Pyramid")
        case .tosses:
            return skillCategory.contains("Tosses")
        case .standingTumbling:
            return skillCategory.contains("Standing Tumbling")
                || (skillCategory.contains("Jumps") && skill.name?.contains("Jump") == false)
        case .runningTumbling:
            return skillCategory.contains("Running Tumbling")
        case .jumps:
            return skillCategory.contains("Jumps")
                || (skillCategory.contains("Standing Tumbling")
                    && skill.name?.contains("Jump") == true)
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

enum ScoringViewMode {
    case overview
    case sections
}

struct SectionBreakdownView: View {
    let team: Team

    var routineSections: [String] {
        guard let skills = team.routine?.skills?.allObjects as? [Skill] else { return [] }
        let stunts = skills.filter {
            ($0.category?.name ?? "").contains("Stunt")
                || ($0.category?.name ?? "").contains("Pyramid")
        }
        let sections = Set(stunts.compactMap { $0.sectionName })
        return Array(sections).sorted()
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                if routineSections.isEmpty {
                    CompactEmptyStateView(
                        message: "No sections with stunts found",
                        systemImage: "rectangle.stack",
                        style: .plain
                    )
                    .padding()
                } else {
                    ForEach(routineSections, id: \.self) { section in
                        VStack(alignment: .leading, spacing: 8) {
                            Text(section)
                                .font(.headline)
                                .padding(.bottom, 4)

                            // Iterate skills in this section
                            if let skills = team.routine?.skills?.allObjects as? [Skill] {
                                let sectionSkills = skills.filter { $0.sectionName == section }
                                ForEach(sectionSkills, id: \.objectID) { skill in
                                    HStack(alignment: .firstTextBaseline) {
                                        Text(skill.name ?? "Unnamed")
                                            .fixedSize(horizontal: false, vertical: true)
                                        Spacer()
                                        Text(skill.difficulty ?? "")
                                            .font(.caption)
                                            .padding(AppConfiguration.UI.smallPadding)
                                            .background(AppConfiguration.Colors.tertiaryBackground)
                                            .cornerRadius(AppConfiguration.UI.smallCornerRadius)
                                    }
                                    .padding(.vertical, 4)
                                    Divider()
                                }
                            }
                        }
                        .padding()
                        .background(Color.gray.opacity(0.05))
                        .cornerRadius(AppConfiguration.UI.smallCornerRadius)
                    }
                }
            }
            .padding()
        }
    }
}
