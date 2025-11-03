import CoreData
import SwiftUI

// MARK: - Stunt Group Card

struct StuntGroupCard: View {
    let stuntGroup: StuntGroup
    let routine: Routine?
    let assignedSkills: [Skill]
    let memberCount: Int
    let stuntGroupViewModel: StuntGroupViewModel
    let onDelete: () -> Void

    @State private var showingEditSheet = false
    @State private var showingDeleteConfirmation = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            StuntGroupHeader(stuntGroup: stuntGroup, memberCount: memberCount)
            
            StuntGroupMembers(stuntGroup: stuntGroup)
            
            StuntGroupAssignedSkills(assignedSkills: assignedSkills)
            
            StuntGroupCardActions(
                onEdit: { showingEditSheet = true },
                onDelete: { showingDeleteConfirmation = true } // This triggers the confirmation dialog
            )
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(UIColor.systemBackground))
                .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)
        )
        .sheet(isPresented: $showingEditSheet) {
            // The parent view is responsible for providing the correct environment objects
            // for the sheet's content.
            EditStuntGroupView(stuntGroup: stuntGroup, stuntGroupViewModel: stuntGroupViewModel)
        }
        .confirmationDialog(
            "Delete Stunt Group",
            isPresented: $showingDeleteConfirmation,
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                onDelete() // Call the provided closure
            }
        } message: {
            Text("Are you sure you want to delete '\(stuntGroup.name ?? "this group")'? This action cannot be undone.")
        }
    }
}

// MARK: - Stunt Group Card Components

/// Header component showing group name and member count
struct StuntGroupHeader: View {
    let stuntGroup: StuntGroup
    let memberCount: Int
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(stuntGroup.name ?? "Unnamed Group")
                    .font(.headline)
                    .foregroundColor(.primary)
                
                Text("\(memberCount)/5 members")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
        }
    }
}

/// Component showing all assigned members of the stunt group
struct StuntGroupMembers: View {
    let stuntGroup: StuntGroup
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Members")
                .font(.subheadline.weight(.semibold))
                .foregroundColor(.primary)
            
            VStack(alignment: .leading, spacing: 6) {
                if let flyer = stuntGroup.flyer {
                    MemberRow(role: "Flyer", athlete: flyer)
                }
                if let spotter = stuntGroup.spotter {
                    MemberRow(role: "Spotter", athlete: spotter)
                }
                if let mainBase = stuntGroup.mainBase {
                    MemberRow(role: "Main Base", athlete: mainBase)
                }
                if let sideBase = stuntGroup.sideBase {
                    MemberRow(role: "Side Base", athlete: sideBase)
                }
                if let frontSpot = stuntGroup.frontSpot {
                    MemberRow(role: "Front Spot", athlete: frontSpot)
                }
            }
        }
    }
}

/// Individual member row showing role and athlete name
private struct MemberRow: View {
    let role: String
    let athlete: Athlete
    
    var body: some View {
        HStack {
            Text(role)
                .font(.caption)
                .foregroundColor(.secondary)
                .frame(width: 80, alignment: .leading)
            
            Text(AthleteNameFormatter.shortName(for: athlete))
                .font(.subheadline)
                .foregroundColor(.primary)
            
            Spacer()
        }
    }
}

/// Component showing assigned skills for the stunt group
struct StuntGroupAssignedSkills: View {
    let assignedSkills: [Skill]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Assigned Skills")
                .font(.subheadline.weight(.semibold))
                .foregroundColor(.primary)
            
            if assignedSkills.isEmpty {
                Text("No skills assigned")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .italic()
            } else {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(assignedSkills, id: \.objectID) { skill in
                        HStack {
                            Text(skill.name ?? "Unknown Skill")
                                .font(.caption)
                            
                            Spacer()
                            
                            if let difficulty = skill.difficulty, !difficulty.isEmpty {
                                Text(difficulty)
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                                    .padding(.horizontal, 4)
                                    .padding(.vertical, 2)
                                    .background(Color.gray.opacity(0.1))
                                    .cornerRadius(3)
                            }
                        }
                    }
                }
            }
        }
    }
}

/// Action buttons for the stunt group card
struct StuntGroupCardActions: View {
    let onEdit: () -> Void
    let onDelete: () -> Void
    
    var body: some View {
        HStack(spacing: 12) {
            Button(action: onEdit) {
                HStack(spacing: 4) {
                    Image(systemName: "pencil")
                    Text("Edit")
                }
                .font(.subheadline)
                .foregroundColor(.blue)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Color.blue.opacity(0.1))
                .cornerRadius(6)
            }
            
            Spacer()
            
            Button(action: onDelete) {
                HStack(spacing: 4) {
                    Image(systemName: "trash")
                    Text("Delete")
                }
                .font(.subheadline)
                .foregroundColor(.red)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Color.red.opacity(0.1))
                .cornerRadius(6)
            }
        }
    }
}

// MARK: - Preview

#Preview {
    // Use the test stack and mock factory for a rich, isolated preview
    let context = SharedTestCoreDataStack.shared.managedObjectContext
    let factory = MockDataFactory(context: context)
    
    // Create a team with a routine, athletes, and skills
    let team = factory.createTeam(name: "Preview Team")
    let routine = factory.createRoutine(team: team)
    let athlete1 = factory.createAthlete(name: "Flyer Athlete", team: team)
    let athlete2 = factory.createAthlete(name: "Main Base", team: team)
    let skill1 = factory.createSkill(name: "Switch Up", routine: routine)
    let skill2 = factory.createSkill(name: "Full Up", routine: routine)
    
    // Create a stunt group and assign members and skills
    let stuntGroup = factory.createStuntGroup(name: "Main Group", team: team)
    stuntGroup.flyer = athlete1
    stuntGroup.mainBase = athlete2
    stuntGroup.addToSkills(skill1)
    stuntGroup.addToSkills(skill2)
    
    factory.saveContext()
    
    // Initialize the view model
    let stuntGroupViewModel = StuntGroupViewModel(coreDataService: BaseCoreDataService(context: context))
    
    return StuntGroupCard(
        stuntGroup: stuntGroup,
        routine: routine,
        assignedSkills: [skill1, skill2],
        memberCount: stuntGroup.filledPositionsCount,
        stuntGroupViewModel: stuntGroupViewModel,
        onDelete: { print("Delete action triggered for preview") }
    )
    .padding()
    .background(Color.gray.opacity(0.1))
}