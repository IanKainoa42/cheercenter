import SwiftUI
import CoreData

struct DynamicStuntPositionView: View {
    let skill: Skill
    let attemptNumber: Int? // Optional - if provided, this is for a specific attempt
    @EnvironmentObject var skillViewModel: SkillViewModel
    @EnvironmentObject var stuntGroupViewModel: StuntGroupViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    
    @FetchRequest private var athletes: FetchedResults<Athlete>
    
    private var currentAttempt: SkillAttempt? {
        guard let attemptNumber = attemptNumber else { return nil }
        return skill.attempts?.first { attempt in
            (attempt as? SkillAttempt)?.attemptNumber == Int16(attemptNumber)
        } as? SkillAttempt
    }
    
    private var isMultiAttempt: Bool {
        return attemptNumber != nil
    }
    
    init(skill: Skill, attemptNumber: Int? = nil) {
        self.skill = skill
        self.attemptNumber = attemptNumber
        // Get athletes from the same team as this skill's routine
        _ = skill.routine?.team ?? skill.section?.routine?.team
        
        self._athletes = CoreDataRequestBuilder.createAthleteFetchRequest(from: skill)
    }
    
    var body: some View {
        SlottedStuntPositionView(
            skill: skill,
            attemptNumber: attemptNumber,
            athletes: Array(athletes),
            onSave: { assignment in
                Task {
                    await createOrUpdateStuntGroup(assignment: assignment)
                }
            },
            onCancel: { dismiss() }
        )
        .environmentObject(skillViewModel)
        .environmentObject(stuntGroupViewModel)
    }
    
    private func createOrUpdateStuntGroup(assignment: StuntGroupAssignment) async {
        guard let team = skill.routine?.team as? Team else { return }
        
        if isMultiAttempt, let attemptNumber = attemptNumber {
            // For multi-attempt skills, assign to specific attempt
            await stuntGroupViewModel.createDynamicStuntGroupForAttempt(
                skill: skill,
                attemptNumber: attemptNumber,
                team: team,
                flyer: assignment.flyer,
                spotter: assignment.spotter,
                mainBase: assignment.mainBase,
                sideBase: assignment.sideBase,
                frontSpot: assignment.frontSpot,
                context: viewContext
            )
        } else {
            // For single attempt skills, use the standard method
            await stuntGroupViewModel.createDynamicStuntGroup(
                for: skill,
                team: team,
                flyer: assignment.flyer,
                spotter: assignment.spotter,
                mainBase: assignment.mainBase,
                sideBase: assignment.sideBase,
                frontSpot: assignment.frontSpot,
                context: viewContext
            )
        }
        
        // Verify the assignment was saved
        await MainActor.run {
            viewContext.refreshAllObjects()
            if isMultiAttempt {
                let assignedAttempts = skillViewModel.getAssignedAttemptsCount(skill)
                print("✅ Verification: Skill '\(skill.name ?? "Unknown")' now has \(assignedAttempts) assigned attempts")
            } else {
                let stuntGroupCount = skill.stuntGroups?.count ?? 0
                print("✅ Verification: Skill '\(skill.name ?? "Unknown")' now has \(stuntGroupCount) stunt groups")
            }
            dismiss()
        }
    }
}


#Preview {
    DynamicStuntPositionView(skill: {
        let context = PersistenceController.shared.container.viewContext
        let skill = Skill(context: context)
        skill.id = UUID()
        skill.name = "Liberty"
        skill.difficulty = "Intermediate"
        return skill
    }())
    .environmentObject(AppStateManager.shared.skillViewModel)
    .environmentObject(AppStateManager.shared.stuntGroupViewModel)
}
