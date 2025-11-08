//
//  MultipleAthletesInspectorView.swift
//  CheerCenter
//
//  Created by Ian Richardson on 1/27/25.
//

import CoreData
import SwiftUI

/// Inspector view for multiple selected athletes showing aggregated skills and bulk actions
struct MultipleAthletesInspectorView: View {
    let selectedAthleteIDs: Set<NSManagedObjectID>
    let team: Team
    
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject var athleteViewModel: AthleteViewModel
    @EnvironmentObject var skillViewModel: SkillViewModel
    
    @State private var aggregatedSkills: [AggregatedSkill] = []
    @State private var selectedSkills: Set<NSManagedObjectID> = []
    @State private var showingDeleteConfirmation = false
    @State private var isProcessing = false
    
    private var selectedAthletes: [Athlete] {
        selectedAthleteIDs.compactMap { objectID in
            try? viewContext.existingObject(with: objectID) as? Athlete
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
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(action: { dismiss() }) {
                        Text("Done")
                    }
                }
            }
            .onAppear {
                loadAggregatedSkills()
            }
            .alert("Remove Skills", isPresented: $showingDeleteConfirmation) {
                Button("Cancel", role: .cancel, action: {})
                Button("Remove", role: .destructive) {
                    removeSelectedSkills()
                }
            } message: {
                if selectedSkills.count == 1 {
                    Text("Remove this skill from all \(selectedAthletes.count) selected athlete(s)?")
                } else {
                    Text("Remove \(selectedSkills.count) skills from all \(selectedAthletes.count) selected athlete(s)?")
                }
            }
        }
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Image(systemName: "person.3")
                .font(.system(size: 48))
                .foregroundColor(.secondary.opacity(0.7))
            
            Text("No Athletes Selected")
                .font(.headline)
                .foregroundColor(.secondary)
            
            Text("Select athletes to view their skills")
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding()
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
                        Button(selectedSkills.count == aggregatedSkills.count ? "Deselect All" : "Select All") {
                            if selectedSkills.count == aggregatedSkills.count {
                                selectedSkills.removeAll()
                            } else {
                                selectedSkills = Set(aggregatedSkills.map { $0.skill.objectID })
                            }
                        }
                        .font(.caption)
                        .foregroundColor(.blue)
                    }
                }
                .padding()
                
                if !selectedSkills.isEmpty {
                    HStack {
                        Text("\(selectedSkills.count) skill(s) selected")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        
                        Spacer()
                        
                        Button(action: {
                            showingDeleteConfirmation = true
                        }) {
                            HStack(spacing: 4) {
                                Image(systemName: "trash")
                                Text("Remove Selected")
                            }
                            .font(.caption)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Color.red)
                            .foregroundColor(.white)
                            .cornerRadius(8)
                        }
                        .disabled(isProcessing)
                    }
                    .padding(.horizontal)
                    .padding(.bottom, 8)
                }
            }
            .background(Color(.systemGroupedBackground))
            
            Divider()
            
            // Skills list
            if aggregatedSkills.isEmpty {
                VStack(spacing: 16) {
                    Image(systemName: "star")
                        .font(.system(size: 48))
                        .foregroundColor(.secondary.opacity(0.7))
                    
                    Text("No Skills Found")
                        .font(.headline)
                        .foregroundColor(.secondary)
                    
                    Text("Selected athletes don't have any skills assigned")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(aggregatedSkills, id: \.skill.objectID) { aggregatedSkill in
                            AggregatedSkillRowView(
                                aggregatedSkill: aggregatedSkill,
                                isSelected: selectedSkills.contains(aggregatedSkill.skill.objectID),
                                onToggle: {
                                    if selectedSkills.contains(aggregatedSkill.skill.objectID) {
                                        selectedSkills.remove(aggregatedSkill.skill.objectID)
                                    } else {
                                        selectedSkills.insert(aggregatedSkill.skill.objectID)
                                    }
                                }
                            )
                        }
                    }
                    .padding()
                }
            }
        }
    }
    
    private func loadAggregatedSkills() {
        var aggregatedMap: [NSManagedObjectID: AggregatedSkill] = [:]
        
        for athlete in selectedAthletes {
            let skillAssignments = athleteViewModel.skillAssignmentService.getSkillAssignments(for: athlete)
            
            for assignment in skillAssignments {
                // Fetch Skill object from Core Data using the skillId UUID
                let request: NSFetchRequest<Skill> = Skill.fetchRequest()
                request.predicate = NSPredicate(format: "id == %@", assignment.skillId as CVarArg)
                request.fetchLimit = 1
                
                guard let skill = try? viewContext.fetch(request).first else { continue }
                let skillID = skill.objectID
                
                if var existing = aggregatedMap[skillID] {
                    existing.athleteCount += 1
                    existing.athletes.append(athlete)
                    aggregatedMap[skillID] = existing
                } else {
                    aggregatedMap[skillID] = AggregatedSkill(
                        skill: skill,
                        sectionName: assignment.sectionName,
                        sectionOrder: assignment.sectionOrder,
                        athleteCount: 1,
                        athletes: [athlete]
                    )
                }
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
            let selectedSkillObjects = selectedSkills.compactMap { objectID in
                try? viewContext.existingObject(with: objectID) as? Skill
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
                for await _ in group { }
            }
            
            // Save context after all operations complete
            await MainActor.run {
                do {
                    try viewContext.save()
                } catch {
                    print("Error removing skills: \(error)")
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
        HStack(spacing: 12) {
            // Selection indicator
            Button(action: onToggle) {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundColor(isSelected ? .blue : .gray)
            }
            .buttonStyle(.plain)
            
            // Skill info
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(aggregatedSkill.skill.name ?? "Unknown Skill")
                        .font(.headline)
                    
                    Spacer()
                    
                    if let difficulty = aggregatedSkill.skill.difficulty, !difficulty.isEmpty {
                        Text(difficulty)
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.gray.opacity(0.1))
                            .cornerRadius(4)
                    }
                }
                
                HStack(spacing: 8) {
                    Text(aggregatedSkill.sectionName)
                        .font(.caption)
                        .foregroundColor(.blue)
                    
                    Text("•")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Text("\(aggregatedSkill.athleteCount) of \(aggregatedSkill.athletes.count) athlete(s)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            Spacer()
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(isSelected ? Color.blue.opacity(0.1) : Color.secondary.opacity(0.05))
        )
        .contentShape(Rectangle())
        .onTapGesture {
            onToggle()
        }
    }
}

