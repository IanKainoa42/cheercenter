import CoreData
import SwiftUI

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
        VStack(spacing: 16) {
            Text("Stunt Position Assignment")
                .font(.headline)
            
            Text("Position picker functionality will be implemented here")
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding()
            
            // Placeholder for position selection UI
            VStack(spacing: 8) {
                Text("Flyer: \(safeAthlete(selectedFlyerId)?.name ?? "Not selected")")
                Text("Spotter: \(safeAthlete(selectedSpotterId)?.name ?? "Not selected")")
                Text("Main Base: \(safeAthlete(selectedMainBaseId)?.name ?? "Not selected")")
                Text("Side Base: \(safeAthlete(selectedSideBaseId)?.name ?? "Not selected")")
                Text("Front Spot: \(safeAthlete(selectedFrontSpotId)?.name ?? "Not selected")")
            }
            .font(.caption)
            .foregroundColor(.secondary)
        }
        .padding()
    }
}

#Preview {
    StuntPositionPickersView(
        athletes: [],
        selectedFlyerId: .constant(nil),
        selectedSpotterId: .constant(nil),
        selectedMainBaseId: .constant(nil),
        selectedSideBaseId: .constant(nil),
        selectedFrontSpotId: .constant(nil),
        groupName: .constant("Group 1"),
        safeAthlete: { _ in nil },
        isAthleteSelectedInOtherPosition: { _, _ in false }
    )
}
