//
//  MultipleAthletesInspectorView.swift
//  CheerCenter
//
//  Created by Ian Richardson on 1/27/25.
//

import CoreData
import SwiftUI
import UIKit

/// Inspector view for multiple selected athletes showing aggregated skills and bulk actions
struct MultipleAthletesInspectorView: View {
    let selectedAthleteIDs: Set<UUID>
    let team: Team

    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject var athleteViewModel: AthleteViewModel
    @EnvironmentObject var skillViewModel: SkillViewModel

    @State private var aggregatedSkills: [AggregatedSkill] = []
    @State private var selectedSkills: Set<UUID> = []
    @State private var showingDeleteConfirmation = false
    @State private var isProcessing = false

    private var selectedAthletes: [Athlete] {
        guard let teamAthletes = team.athletes as? Set<Athlete> else { return [] }
        return selectedAthleteIDs.compactMap { athleteID in
            teamAthletes.first { $0.id == athleteID }
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if selectedAthletes.isEmpty {
                    emptyStateView
                } else {
                    skillsListView
                }
            }
            .navigationTitle("Selected Athletes (\(selectedAthletes.count))")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(action: { dismiss() }) {
                        Text("Done")
                    }
                    .fontWeight(.bold)
                }
            }
            .onAppear {
                loadAggregatedSkills()
            }
            .alert("Remove Skills", isPresented: $showingDeleteConfirmation) {
                Button("Cancel", role: .cancel) {}
                Button("Remove", role: .destructive) {
                    removeSelectedSkills()
                }
            } message: {
                if selectedSkills.count == 1 {
                    Text(
                        "Remove this skill from all \(selectedAthletes.count) selected athlete(s)?")
                } else {
                    Text(
                        "Remove \(selectedSkills.count) skills from all \(selectedAthletes.count) selected athlete(s)?"
                    )
                }
            }
            .interactiveDismissDisabled(isProcessing)
            .presentationDetents([.medium, .large])
        }
    }

    private var emptyStateView: some View {
        EmptyStateView(
            systemImage: "person.3",
            title: "No Athletes Selected",
            message: "Select athletes to view their skills"
        )
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var skillsListView: some View {
        VStack(spacing: 0) {
            // Header with selection controls
            VStack(spacing: 12) {
                HStack {
                    Text("Skills across \(selectedAthletes.count) athlete(s)")
                        .font(.headline)
                        .fontWeight(.semibold)

                    Spacer()

                    if !aggregatedSkills.isEmpty {
                        BulkSelectionButton(
                            isSelectedAll: selectedSkills.count == aggregatedSkills.count,
                            action: {
                                if selectedSkills.count == aggregatedSkills.count {
                                    selectedSkills.removeAll()
                                } else {
                                    selectedSkills = Set(aggregatedSkills.compactMap { $0.skill.id })
                                }
                            },
                            foregroundColor: AppConfiguration.Colors.primary
                        )
                    }
                }
                .padding()

                if !selectedSkills.isEmpty {
                    HStack {
                        Text("\(selectedSkills.count) skill(s) selected")
                            .font(.subheadline)
                            .foregroundColor(.secondary)

                        Spacer()

                        Button(action: {
                            showingDeleteConfirmation = true
                        }) {
                            HStack(spacing: 4) {
                                Image(systemName: "trash")
                                Text("Remove Selected")
                            }
                            .font(.subheadline)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Color.red)
                            .foregroundColor(.white)
                            .cornerRadius(AppConfiguration.UI.smallCornerRadius)
                        }
                        .disabled(isProcessing)
                    }
                    .padding(.horizontal)
                    .padding(.bottom, 8)
                }
            }
            .background(AppConfiguration.Colors.secondaryBackground)

            Divider()

            // Skills list
            if aggregatedSkills.isEmpty {
                EmptyStateView(
                    systemImage: "star",
                    title: "No Skills Found",
                    message: "Selected athletes don't have any skills assigned"
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(aggregatedSkills, id: \.skill.objectID) { aggregatedSkill in
                            AggregatedSkillRowView(
                                aggregatedSkill: aggregatedSkill,
                                isSelected: selectedSkills.contains(
                                    aggregatedSkill.skill.id ?? UUID())
                            ) {
                                    if selectedSkills.contains(aggregatedSkill.skill.id ?? UUID()) {
                                        selectedSkills.remove(aggregatedSkill.skill.id ?? UUID())
                                    } else {
                                        selectedSkills.insert(aggregatedSkill.skill.id ?? UUID())
                                    }
                            }
                        }
                    }
                    .padding()
                }
            }
        }
    }

    private func loadAggregatedSkills() {
        var aggregatedMap: [UUID: AggregatedSkill] = [:]

        // Pass 1: Collect all unique skill UUIDs to fetch them in a single batch
        var skillUUIDs: Set<UUID> = []
        var athleteAssignments: [(Athlete, SkillAssignment)] = []

        for athlete in selectedAthletes {
            let skillAssignments = athleteViewModel.skillAssignmentService.getSkillAssignments(
                for: athlete)
            for assignment in skillAssignments {
                skillUUIDs.insert(assignment.skillId)
                athleteAssignments.append((athlete, assignment))
            }
        }

        // Pass 2: Batch fetch all required skills
        let skillDictionary: [UUID: Skill]
        if !skillUUIDs.isEmpty {
            let request: NSFetchRequest<Skill> = Skill.fetchRequest()
            request.predicate = NSPredicate(format: "id IN %@", skillUUIDs as CVarArg)

            do {
                let fetchedSkills = try viewContext.fetch(request)
                // Use Dictionary(uniqueKeysWithValues:) to create the lookup table.
                // We use .lazy.compactMap to avoid intermediate arrays and safely unwrap IDs.
                skillDictionary = Dictionary(
                    uniqueKeysWithValues: fetchedSkills.lazy.compactMap { skill in
                        guard let id = skill.id else { return nil }
                        return (id, skill)
                    }
                )
            } catch {
                AppLogger.error("Failed to batch fetch skills: \(error.localizedDescription)", category: .coreData)
                skillDictionary = [:]
            }
        } else {
            skillDictionary = [:]
        }

        // Pass 3: Build the aggregated map using the O(1) dictionary lookup
        for (athlete, assignment) in athleteAssignments {
            guard let skill = skillDictionary[assignment.skillId],
                  let skillUUID = skill.id else { continue }

            if var existing = aggregatedMap[skillUUID] {
                existing.athleteCount += 1
                existing.athletes.append(athlete)
                aggregatedMap[skillUUID] = existing
            } else {
                aggregatedMap[skillUUID] = AggregatedSkill(
                    skill: skill,
                    sectionName: assignment.sectionName,
                    sectionOrder: assignment.sectionOrder,
                    athleteCount: 1,
                    athletes: [athlete]
                )
            }
        }

        // Sort by section, then by skill name
        aggregatedSkills = aggregatedMap.values.sorted { first, second in
            if first.sectionName != second.sectionName {
                return first.sectionName < second.sectionName
            }
            return first.sectionOrder < second.sectionOrder
        }
    }

    private func removeSelectedSkills() {
        guard !selectedSkills.isEmpty else { return }

        isProcessing = true

        Task {
            let selectedSkillObjects = selectedSkills.compactMap { skillUUID in
                aggregatedSkills.first { $0.skill.id == skillUUID }?.skill
            }

            // Create a task group to wait for all unassignments
            await withTaskGroup(of: Void.self) { group in
                for skill in selectedSkillObjects {
                    for athlete in selectedAthletes {
                        group.addTask {
                            await MainActor.run {
                                skillViewModel.unassignAthlete(
                                    athlete,
                                    from: skill,
                                    context: viewContext
                                )
                            }
                        }
                    }
                }

                // Wait for all tasks to complete
                for await _ in group {}
            }

            // Save context after all operations complete
            await MainActor.run {
                do {
                    try viewContext.save()
                } catch {
                    AppLogger.error(
                        "Failed to update skill assignment: \(error.localizedDescription)",
                        category: .ui)
                }

                // Reload skills
                loadAggregatedSkills()
                selectedSkills.removeAll()
                isProcessing = false
            }
        }
    }
}

// MARK: - Supporting Models and Views

struct AggregatedSkill {
    let skill: Skill
    let sectionName: String
    let sectionOrder: Int16
    var athleteCount: Int
    var athletes: [Athlete]
}

struct AggregatedSkillRowView: View {
    let aggregatedSkill: AggregatedSkill
    let isSelected: Bool
    let onToggle: () -> Void

    var body: some View {
        Button(action: {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            onToggle()
        }) {
            HStack(spacing: 12) {
                // Selection indicator
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundColor(isSelected ? AppConfiguration.Colors.primary : .gray)
                    .frame(minWidth: 44, minHeight: 44)
                    .accessibilityHidden(true)

                // Skill info
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(aggregatedSkill.skill.name ?? "Unknown Skill")
                            .font(.headline)
                            .foregroundColor(.primary)

                        Spacer()

                        if let difficulty = aggregatedSkill.skill.difficulty, !difficulty.isEmpty {
                            Text(difficulty)
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.gray.opacity(0.1))
                                .cornerRadius(AppConfiguration.UI.smallCornerRadius)
                        }
                    }

                    HStack(spacing: 8) {
                        Text(aggregatedSkill.sectionName)
                            .font(.subheadline)
                            .foregroundColor(AppConfiguration.Colors.primary)

                        Text("•")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .accessibilityHidden(true)

                        Text(
                            "\(aggregatedSkill.athleteCount) of \(aggregatedSkill.athletes.count) athlete(s)"
                        )
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    }
                }

                Spacer()
            }
            .padding()
            .background(
                RoundedRectangle(cornerRadius: AppConfiguration.UI.smallCornerRadius)
                    .fill(isSelected ? AppConfiguration.Colors.primary.opacity(0.1) : Color.secondary.opacity(0.05))
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(aggregatedSkill.skill.name ?? "Unknown Skill")
        .accessibilityHint(isSelected ? "Deselects skill" : "Selects skill")
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : [.isButton])
    }
}
