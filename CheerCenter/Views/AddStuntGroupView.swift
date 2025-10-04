import SwiftUI
import CoreData

struct AddStuntGroupView: View {
    let team: Team
    @EnvironmentObject var stuntGroupViewModel: StuntGroupViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var groupName = NSLocalizedString("Select a Flyer", comment: "Default group name when no flyer selected")
    // Athlete IDs as String URIs - can be nil when athletes are deleted
    // Explicit String? type ensures SwiftUI picker type safety
    @State private var selectedFlyerId: String?
    @State private var selectedSpotterId: String?
    @State private var selectedMainBaseId: String?
    @State private var selectedSideBaseId: String?
    @State private var selectedFrontSpotId: String?
    
    // Real-time athletes data using @FetchRequest
    @FetchRequest private var athletesFetch: FetchedResults<Athlete>
    
    // Computed property to convert FetchedResults to Array for onChange
    // Preserves the sorting from @FetchRequest for consistent alphabetical order
    private var athletes: [Athlete] {
        Array(athletesFetch)
    }
    
    // Save operation state
    @State private var isSaving = false
    @State private var saveError: String?
    @State private var showSaveError = false
    
    init(team: Team) {
        self.team = team
        
        // Initialize @FetchRequest for athletes filtered by team
        self._athletesFetch = FetchRequest<Athlete>(
            sortDescriptors: [NSSortDescriptor(keyPath: \Athlete.name, ascending: true)],
            predicate: NSPredicate(format: "team == %@", team)
        )
    }
    
    private func athlete(for id: String?) -> Athlete? {
        guard let idString = id else { return nil }
        return athletes.first { $0.objectID.uriRepresentation().absoluteString == idString }
    }
    
    /// Checks if an athlete is already selected in any other position within this stunt group
    private func isAthleteSelectedInOtherPosition(_ athleteId: String?, excluding: StuntRole) -> Bool {
        guard let athleteId else { return false }
        
        switch excluding {
        case .flyer:
            return selectedSpotterId == athleteId || 
                   selectedMainBaseId == athleteId || 
                   selectedSideBaseId == athleteId || 
                   selectedFrontSpotId == athleteId
        case .spotter:
            return selectedFlyerId == athleteId || 
                   selectedMainBaseId == athleteId || 
                   selectedSideBaseId == athleteId || 
                   selectedFrontSpotId == athleteId
        case .mainBase:
            return selectedFlyerId == athleteId || 
                   selectedSpotterId == athleteId || 
                   selectedSideBaseId == athleteId || 
                   selectedFrontSpotId == athleteId
        case .sideBase:
            return selectedFlyerId == athleteId || 
                   selectedSpotterId == athleteId || 
                   selectedMainBaseId == athleteId || 
                   selectedFrontSpotId == athleteId
        case .frontSpot:
            return selectedFlyerId == athleteId || 
                   selectedSpotterId == athleteId || 
                   selectedMainBaseId == athleteId || 
                   selectedSideBaseId == athleteId
        }
    }
    
    // Note: Athletes are now automatically updated via @FetchRequest
    
    
    // MARK: - Validation Methods
    
    /// Validates that no athlete is assigned to multiple positions
    private var hasDuplicateAssignments: Bool {
        let assignment = StuntGroupValidationUtils.StuntGroupAssignment(
            selectedFlyerId: selectedFlyerId,
            selectedSpotterId: selectedSpotterId,
            selectedMainBaseId: selectedMainBaseId,
            selectedSideBaseId: selectedSideBaseId,
            selectedFrontSpotId: selectedFrontSpotId
        )
        return StuntGroupValidationUtils.hasDuplicateAssignments(assignment)
    }
    
    /// Validates that all required fields are filled and no duplicates exist
    private var isFormValid: Bool {
        return StuntGroupValidationUtils.isFormValid(
            selectedFlyerId: selectedFlyerId,
            selectedSpotterId: selectedSpotterId,
            selectedMainBaseId: selectedMainBaseId,
            selectedSideBaseId: selectedSideBaseId,
            selectedFrontSpotId: selectedFrontSpotId
        )
    }
    
    /// Gets a list of duplicate assignments for user feedback
    private var duplicateAssignmentsMessage: String {
        let assignment = StuntGroupValidationUtils.StuntGroupAssignment(
            selectedFlyerId: selectedFlyerId,
            selectedSpotterId: selectedSpotterId,
            selectedMainBaseId: selectedMainBaseId,
            selectedSideBaseId: selectedSideBaseId,
            selectedFrontSpotId: selectedFrontSpotId
        )
        return StuntGroupValidationUtils.duplicateAssignmentsMessage(
            assignment,
            athleteLookup: { athlete(for: $0) }
        )
    }
    
    var body: some View {
        UnifiedStuntPositionView(
            athletes: athletes,
            onSave: { assignment in
                Task {
                    await saveStuntGroup(assignment: assignment)
                }
            },
            onCancel: { dismiss() }
        )
        .environmentObject(stuntGroupViewModel)
        .alert(NSLocalizedString("Save Error", comment: "Alert title for save errors"), isPresented: $showSaveError) {
            Button(NSLocalizedString("OK", comment: "Button to dismiss alert")) {
                showSaveError = false
                saveError = nil
            }
        } message: {
            Text(saveError ?? NSLocalizedString("An unknown error occurred while saving.", comment: "Default error message for save failures"))
        }
    }
    
    private func saveStuntGroup(assignment: StuntGroupAssignment) async {
        guard !isSaving else { return }
        
        isSaving = true
        saveError = nil
        
        stuntGroupViewModel.setTeam(team)
        stuntGroupViewModel.selectedFlyer = assignment.flyer
        stuntGroupViewModel.selectedSpotter = assignment.spotter
        stuntGroupViewModel.selectedMainBase = assignment.mainBase
        stuntGroupViewModel.selectedSideBase = assignment.sideBase
        stuntGroupViewModel.selectedFrontSpot = assignment.frontSpot
        stuntGroupViewModel.newStuntGroupName = assignment.flyer?.name ?? NSLocalizedString("New Stunt Group", comment: "Default stunt group name")
        
        do {
            try await stuntGroupViewModel.addStuntGroup()
            
            await MainActor.run {
                isSaving = false
                dismiss()
            }
        } catch {
            await MainActor.run {
                isSaving = false
                saveError = error.localizedDescription
                showSaveError = true
            }
        }
    }
}

private func makeSampleTeam() -> NSManagedObject {
    let context = PersistenceController.shared.container.viewContext
    guard let entity = NSEntityDescription.entity(forEntityName: "Team", in: context) else {
        fatalError("Failed to find Team entity description in makeSampleTeam.")
    }
    let t = NSManagedObject(entity: entity, insertInto: context)
    t.setValue(UUID(), forKey: "id")
    t.setValue(NSLocalizedString("Sample Team", comment: "Sample team name for preview"), forKey: "name")
    t.setValue(Date(), forKey: "createdDate")
    return t
}

#Preview {
    let context = PersistenceController.shared.container.viewContext
    let team = Team(context: context)
    team.id = UUID()
    team.name = NSLocalizedString("Sample Team", comment: "Sample team name for preview")
    team.createdDate = Date()
    return AddStuntGroupView(team: team)
        .environmentObject(StuntGroupViewModel())
}
