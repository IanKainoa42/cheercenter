import CoreData
import SwiftUI

#if canImport(UIKit)
    import UIKit
#endif

// MARK: - Stunt Group Card

/// A pure display component for a Stunt Group Card.
/// Wraps content in a styled card background.
/// Note: Navigation and Actions should be handled by the parent container.
struct StuntGroupCard: View {
    @ObservedObject var stuntGroup: StuntGroup
    let routine: Routine?
    let stuntGroupViewModel: StuntGroupViewModel
    let onDelete: () -> Void
    
    var body: some View {
        NavigationLink(value: stuntGroup) {
            VStack(alignment: .leading, spacing: 12) {
                StuntGroupHeader(stuntGroup: stuntGroup, memberCount: stuntGroup.filledPositionsCount)
                
                StuntGroupMemberGrid(stuntGroup: stuntGroup)
                
                StuntGroupAssignedSkills(skills: stuntGroup.skills)
                    .equatable()
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(UIColor.secondarySystemGroupedBackground))
                    .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)
            )
        }
        .contextMenu {
            Button(role: .destructive, action: onDelete) {
                Label("Delete", systemImage: "trash")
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
                    
                    let isComplete = memberCount == StuntPosition.all.count
                    Text("\(memberCount)/\(StuntPosition.all.count) members")
                        .font(.caption)
                        .foregroundColor(isComplete ? .green : .orange)
                        .accessibilityLabel("\(memberCount) of \(StuntPosition.all.count) positions filled, \(isComplete ? "Complete" : "Incomplete")")
                }
                
                Spacer()
                
                // Chevron is decorative to indicate this is likely tappable
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .accessibilityHidden(true)
            }
        }
    }
    
    
    /// Component showing assigned skills for the stunt group
    /// Conforms to Equatable to prevent unnecessary re-sorting of skills when the skill set hasn't changed
    struct StuntGroupAssignedSkills: View, Equatable {
        let skills: NSSet?

        static func == (lhs: StuntGroupAssignedSkills, rhs: StuntGroupAssignedSkills) -> Bool {
            // Using pointer equality for the NSSet prevents re-rendering (and re-sorting)
            // if the relationship object hasn't changed.
            lhs.skills === rhs.skills
        }
        
        var body: some View {
            // Sorting happens here, only when body is re-evaluated
            let assignedSkills = (skills as? Set<Skill> ?? []).sorted { ($0.name ?? "") < ($1.name ?? "") }

            return VStack(alignment: .leading, spacing: 8) {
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
                                    DifficultyBadge(difficulty: difficulty)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
    
    
    // MARK: - Preview
    
#if DEBUG
    #Preview {
        StuntGroupCardPreview()
    }
    
    @MainActor
    private struct StuntGroupCardPreview: View {
        // swiftlint:disable:next mainactor_context_access
        private let previewData = createPreviewData()
        
        struct PreviewData {
            let stuntGroup: StuntGroup
            let routine: Routine
            let context: NSManagedObjectContext
        }
        
        var body: some View {
            NavigationStack {
                StuntGroupCard(
                    stuntGroup: previewData.stuntGroup,
                    routine: previewData.routine,
                    stuntGroupViewModel: StuntGroupViewModel()
                ) {
                    AppLogger.ui("Delete action triggered for preview", level: .debug)
                }
            }
            .environment(\.managedObjectContext, previewData.context)
        }
        
        @MainActor
        private static func createPreviewData() -> PreviewData {
            let controller = PersistenceController(inMemory: true)
            let context = controller.container.viewContext
            
            // Create a team with a routine
            let team = Team(context: context)
            team.id = UUID()
            team.name = "Preview Team"
            team.level = 1
            team.createdDate = Date()
            
            let routine = Routine(context: context)
            routine.id = UUID()
            routine.createdDate = Date()
            routine.team = team
            
            // Create athletes
            let athlete1 = Athlete(context: context)
            athlete1.id = UUID()
            athlete1.name = "Flyer Athlete"
            athlete1.team = team
            
            let athlete2 = Athlete(context: context)
            athlete2.id = UUID()
            athlete2.name = "Main Base"
            athlete2.team = team
            
            // Create skills
            let skill1 = Skill(context: context)
            skill1.id = UUID()
            skill1.name = "Switch Up"
            skill1.difficulty = "Level 2"
            skill1.sectionName = "Stunts"
            skill1.sectionOrder = 1
            skill1.routine = routine
            
            let skill2 = Skill(context: context)
            skill2.id = UUID()
            skill2.name = "Full Up"
            skill2.difficulty = "Level 2"
            skill2.sectionName = "Stunts"
            skill2.sectionOrder = 2
            skill2.routine = routine
            
            // Create a stunt group and assign members and skills
            let stuntGroup = StuntGroup(context: context)
            stuntGroup.id = UUID()
            stuntGroup.name = "Main Group"
            stuntGroup.team = team
            stuntGroup.createdDate = Date()
            stuntGroup.flyer = athlete1
            stuntGroup.mainBase = athlete2
            stuntGroup.addToSkills(skill1)
            stuntGroup.addToSkills(skill2)
            
            _ = try? context.save()
            
            return PreviewData(
                stuntGroup: stuntGroup,
                routine: routine,
                context: context
            )
        }
    }
#endif
}
