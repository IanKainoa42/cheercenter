import SwiftUI
import CoreData

struct DynamicStuntPositionView: View {
    let skill: Skill
    @EnvironmentObject var skillViewModel: SkillViewModel
    @EnvironmentObject var stuntGroupViewModel: StuntGroupViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    
    @FetchRequest private var athletes: FetchedResults<Athlete>
    
    
    init(skill: Skill) {
        self.skill = skill
        // Get athletes from the same team as this skill's routine
        _ = skill.routine?.team ?? skill.section?.routine?.team
        
        self._athletes = CoreDataRequestBuilder.createAthleteFetchRequest(from: skill)
    }
    
    var body: some View {
        SlottedStuntPositionView(
            skill: skill,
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
        
        // Assign directly to skill
        await stuntGroupViewModel.createDynamicStuntGroup(
            for: skill,
            team: team,
            flyer: assignment.flyer,
            spotter: assignment.spotter,
            mainBase: assignment.mainBase,
            sideBase: assignment.sideBase,
            frontSpot: assignment.frontSpot,
            groupName: assignment.groupName,
            context: viewContext
        )
        
        // Verify the assignment was saved
        await MainActor.run {
            viewContext.refreshAllObjects()
            let stuntGroupCount = skill.stuntGroups?.count ?? 0
            print("✅ Verification: Skill '\(skill.name ?? "Unknown")' now has \(stuntGroupCount) stunt groups")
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
