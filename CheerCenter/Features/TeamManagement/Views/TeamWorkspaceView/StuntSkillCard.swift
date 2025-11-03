import CoreData
import SwiftUI

// MARK: - Stunt Skill Card

struct StuntSkillCard: View {
    let skill: Skill
    let assignedGroups: [StuntGroup]
    let onManageAssignments: (Skill) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            StuntSkillHeader(skill: skill, hasAssignments: !assignedGroups.isEmpty)
            
            StuntSkillAssignedGroups(assignedGroups: assignedGroups)
            
            StuntSkillCardActions(hasAssignments: !assignedGroups.isEmpty) {
                onManageAssignments(skill)
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(UIColor.systemBackground))
                .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)
        )
    }
}

// MARK: - Stunt Skill Card Components

/// Header component showing skill name, difficulty, and assignment status
struct StuntSkillHeader: View {
    let skill: Skill
    let hasAssignments: Bool
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(skill.name ?? "Unnamed Skill")
                    .font(.headline)
                    .foregroundColor(.primary)
                
                if let difficulty = skill.difficulty, !difficulty.isEmpty {
                    Text(difficulty)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            Spacer()
            
            if hasAssignments {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(.green)
                    .font(.title3)
            } else {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundColor(.orange)
                    .font(.caption)
            }
        }
    }
}

/// Component showing assigned stunt groups for the skill
struct StuntSkillAssignedGroups: View {
    let assignedGroups: [StuntGroup]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Assigned Groups")
                .font(.subheadline.weight(.semibold))
                .foregroundColor(.primary)
            
            if assignedGroups.isEmpty {
                Text("No groups assigned")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .italic()
            } else {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(assignedGroups, id: \.objectID) { group in
                        HStack {
                            Image(systemName: "person.3.fill")
                                .foregroundColor(.blue)
                                .font(.caption)
                            
                            Text(group.name ?? "Unnamed Group")
                                .font(.caption)
                                .foregroundColor(.primary)
                            
                            Spacer()
                        }
                    }
                }
            }
        }
    }
}

/// Action button for managing skill assignments
struct StuntSkillCardActions: View {
    let hasAssignments: Bool
    let onManageAssignments: () -> Void
    
    var body: some View {
        Button(action: onManageAssignments) {
            HStack(spacing: 4) {
                Image(systemName: hasAssignments ? "pencil" : "plus.circle")
                Text(hasAssignments ? "Manage Assignments" : "Assign Groups")
            }
            .font(.subheadline)
            .foregroundColor(.blue)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .background(Color.blue.opacity(0.1))
            .cornerRadius(8)
        }
    }
}

// MARK: - Preview

#Preview {
    // Use the test stack and mock factory for a rich, isolated preview
    let context = SharedTestCoreDataStack.shared.managedObjectContext
    let factory = MockDataFactory(context: context)
    
    // Create a team, routine, and some stunt groups
    let team = factory.createTeam(name: "Preview Team")
    let routine = factory.createRoutine(team: team)
    let group1 = factory.createStuntGroup(name: "Main Group", team: team)
    let group2 = factory.createStuntGroup(name: "Side Group", team: team)
    
    // Create a skill and assign the groups to it
    let skill = factory.createSkill(name: "Switch Up", routine: routine)
    skill.addToStuntGroups(group1)
    skill.addToStuntGroups(group2)
    
    factory.saveContext()
    
    // The assigned groups for the card
    let assignedGroups = (skill.stuntGroups as? Set<StuntGroup> ?? []).sorted { ($0.name ?? "") < ($1.name ?? "") }
    
    return StuntSkillCard(
        skill: skill,
        assignedGroups: assignedGroups,
        onManageAssignments: { skill in
            print("Manage assignments for \(skill.name ?? "Unknown")")
        }
    )
    .padding()
    .background(Color.gray.opacity(0.1))
}
}