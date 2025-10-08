import SwiftUI
import CoreData

struct StuntPositionPickersView: View {
    let athletes: [Athlete]
    @Binding var selectedFlyerId: NSManagedObjectID?
    @Binding var selectedSpotterId: NSManagedObjectID?
    @Binding var selectedMainBaseId: NSManagedObjectID?
    @Binding var selectedSideBaseId: NSManagedObjectID?
    @Binding var selectedFrontSpotId: NSManagedObjectID?
    @Binding var groupName: String
    
    let safeAthlete: (NSManagedObjectID?) -> Athlete?
    let isAthleteSelectedInOtherPosition: (NSManagedObjectID?, StuntRole) -> Bool
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            StuntPositionPicker(
                role: .flyer,
                athletes: athletes,
                selectedId: $selectedFlyerId,
                onSelectionChange: { newId in
                    if let flyer = safeAthlete(newId) {
                        groupName = flyer.name ?? NSLocalizedString("Unknown Flyer", comment: "Default group name when flyer is unknown")
                    } else {
                        groupName = NSLocalizedString("Select a Flyer", comment: "Default group name when no flyer selected")
                    }
                },
                safeAthlete: safeAthlete,
                isAthleteSelectedInOtherPosition: isAthleteSelectedInOtherPosition
            )
            
            StuntPositionPicker(
                role: .spotter,
                athletes: athletes,
                selectedId: $selectedSpotterId,
                onSelectionChange: { _ in },
                safeAthlete: safeAthlete,
                isAthleteSelectedInOtherPosition: isAthleteSelectedInOtherPosition
            )
            
            StuntPositionPicker(
                role: .mainBase,
                athletes: athletes,
                selectedId: $selectedMainBaseId,
                onSelectionChange: { _ in },
                safeAthlete: safeAthlete,
                isAthleteSelectedInOtherPosition: isAthleteSelectedInOtherPosition
            )
            
            StuntPositionPicker(
                role: .sideBase,
                athletes: athletes,
                selectedId: $selectedSideBaseId,
                onSelectionChange: { _ in },
                safeAthlete: safeAthlete,
                isAthleteSelectedInOtherPosition: isAthleteSelectedInOtherPosition
            )
            
            StuntPositionPicker(
                role: .frontSpot,
                athletes: athletes,
                selectedId: $selectedFrontSpotId,
                onSelectionChange: { _ in },
                safeAthlete: safeAthlete,
                isAthleteSelectedInOtherPosition: isAthleteSelectedInOtherPosition
            )
        }
    }
}

#Preview {
    let context = PersistenceController.shared.container.viewContext
    let team = Team(context: context)
    team.id = UUID()
    team.name = "Sample Team"
    team.createdDate = Date()
    
    let athlete1 = Athlete(context: context)
    athlete1.id = UUID()
    athlete1.name = "Athlete 1"
    athlete1.team = team
    
    let athlete2 = Athlete(context: context)
    athlete2.id = UUID()
    athlete2.name = "Athlete 2"
    athlete2.team = team
    
    return StuntPositionPickersView(
        athletes: [athlete1, athlete2],
        selectedFlyerId: .constant(nil),
        selectedSpotterId: .constant(nil),
        selectedMainBaseId: .constant(nil),
        selectedSideBaseId: .constant(nil),
        selectedFrontSpotId: .constant(nil),
        groupName: .constant("Sample Group"),
        safeAthlete: { _ in nil },
        isAthleteSelectedInOtherPosition: { _, _ in false }
    )
    .environmentObject(AppStateManager.shared.stuntGroupViewModel)
}
