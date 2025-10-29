import CoreData
import SwiftUI

// MARK: - Sequence Matrix View

struct SequenceMatrixView: View {
    let sequenceName: String
    let skills: [Skill]
    let groups: [StuntGroup]
    let skillViewModel: SkillViewModel
    let viewContext: NSManagedObjectContext
    let onAddSkill: () -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(sequenceName)
                    .font(.headline)
                Spacer()
                Button(action: onAddSkill) {
                    HStack {
                        Image(systemName: "plus.circle.fill")
                        Text("Add Skill")
                    }
                    .font(.caption)
                }
                .buttonStyle(.bordered)
            }
            .padding(.horizontal)
            
            if skills.isEmpty {
                EmptyStateView(
                    systemImage: "star.circle",
                    title: "No Skills",
                    message: "Add skills to this section",
                    actionTitle: "Add Skill"
                ) {
                    onAddSkill()
                }
                .padding()
            } else {
                ScrollView([.horizontal, .vertical]) {
                    VStack(alignment: .leading, spacing: 8) {
                        StuntSequencesHeaderRow(groups: groups)
                        
                        ForEach(skills, id: \.self) { skill in
                            StuntSequencesRow(
                                skill: skill,
                                groups: groups,
                                skillViewModel: skillViewModel,
                                viewContext: viewContext
                            )
                        }
                        .onMove(perform: moveSkill)
                        .onDelete(perform: deleteSkill)
                    }
                    .padding()
                }
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color(UIColor.secondarySystemBackground))
                )
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .padding(.horizontal)
            }
        }
        .padding(.vertical)
    }
    
    private func moveSkill(from source: IndexSet, to destination: Int) {
        var updatedSkills = skills
        updatedSkills.move(fromOffsets: source, toOffset: destination)
        
        for (index, skill) in updatedSkills.enumerated() {
            skill.sectionOrder = Int16(index)
        }
        
        do {
            try viewContext.save()
        } catch {
            print("Error saving skill order: \(error.localizedDescription)")
        }
    }
    
    private func deleteSkill(at offsets: IndexSet) {
        var remainingSkills = skills
        
        // First, remove the skills from the array
        remainingSkills.remove(atOffsets: offsets)
        
        // Now, delete the objects from Core Data
        for index in offsets {
            let skillToDelete = skills[index]
            viewContext.delete(skillToDelete)
        }
        
        // Finally, re-index the remaining skills to ensure the sequence is contiguous
        for (index, skill) in remainingSkills.enumerated() {
            skill.sectionOrder = Int16(index)
        }
        
        do {
            try viewContext.save()
        } catch {
            print("Error saving context after deleting and re-indexing skills: \(error.localizedDescription)")
        }
    }
}

// MARK: - Stunt Sequences Matrix Components

private struct StuntSequencesHeaderRow: View {
    let groups: [StuntGroup]

    var body: some View {
        HStack(spacing: 12) {
            Text("Skill")
                .font(.caption.weight(.semibold))
                .frame(width: 160, alignment: .leading)

            ForEach(groups, id: \.objectID) { group in
                Text(group.name ?? "Group")
                    .font(.caption.weight(.semibold))
                    .frame(width: 72)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
            }
        }
    }
}

private struct StuntSequencesRow: View {
    @ObservedObject var skill: Skill
    let groups: [StuntGroup]
    let skillViewModel: SkillViewModel
    let viewContext: NSManagedObjectContext

    var body: some View {
        HStack(spacing: 12) {
            Text(skill.name ?? "Unknown Skill")
                .font(.subheadline)
                .frame(width: 160, alignment: .leading)
                .lineLimit(1)
                .truncationMode(.tail)

            ForEach(groups, id: \.objectID) { group in
                StuntAssignmentToggle(
                    skill: skill,
                    group: group,
                    skillViewModel: skillViewModel,
                    viewContext: viewContext
                )
            }
        }
    }
}

private struct StuntAssignmentToggle: View {
    @ObservedObject var skill: Skill
    @ObservedObject var group: StuntGroup
    let skillViewModel: SkillViewModel
    let viewContext: NSManagedObjectContext

    private var isAssigned: Bool {
        guard let stuntGroups = skill.stuntGroups as? Set<StuntGroup> else { return false }
        return stuntGroups.contains { $0.objectID == group.objectID }
    }

    var body: some View {
        Button(action: toggleAssignment) {
            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .stroke(isAssigned ? Color.accentColor : Color.gray.opacity(0.4), lineWidth: 1)
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(isAssigned ? Color.accentColor : Color.clear)
                    )
                    .frame(width: 44, height: 44)

                if isAssigned {
                    Image(systemName: "checkmark")
                        .foregroundColor(.white)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(group.name ?? "Group") assigned to \(skill.name ?? "Skill")")
        .accessibilityValue(isAssigned ? "Assigned" : "Not Assigned")
    }

    private func toggleAssignment() {
        if isAssigned {
            skillViewModel.unassignStuntGroup(group, from: skill, context: viewContext)
        } else {
            skillViewModel.assignStuntGroup(group, to: skill, context: viewContext)
        }
    }
}