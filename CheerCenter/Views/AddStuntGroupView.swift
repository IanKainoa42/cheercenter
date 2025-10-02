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
        return StuntGroupValidationUtils.hasDuplicateAssignments(
            selectedFlyerId: selectedFlyerId,
            selectedSpotterId: selectedSpotterId,
            selectedMainBaseId: selectedMainBaseId,
            selectedSideBaseId: selectedSideBaseId,
            selectedFrontSpotId: selectedFrontSpotId
        )
    }
    
    /// Validates that all required fields are filled and no duplicates exist
    private var isFormValid: Bool {
        let assignment = StuntGroupValidationUtils.StuntGroupAssignment(
            selectedFlyerId: selectedFlyerId,
            selectedSpotterId: selectedSpotterId,
            selectedMainBaseId: selectedMainBaseId,
            selectedSideBaseId: selectedSideBaseId,
            selectedFrontSpotId: selectedFrontSpotId
        )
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
        VStack(spacing: 20) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Group Name: \(groupName)")
                        .font(.headline)
                        .foregroundColor(.blue)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding()
                .background(Color.gray.opacity(0.1))
                .cornerRadius(10)
                
                // Duplicate assignment warning
                if hasDuplicateAssignments {
                    HStack {
                        Image(systemName: "person.2.fill")
                            .foregroundColor(.orange)
                        Text(duplicateAssignmentsMessage)
                            .font(.caption)
                            .foregroundColor(.orange)
                        Spacer()
                    }
                    .padding()
                    .background(Color.orange.opacity(0.1))
                    .cornerRadius(8)
                }
                
                VStack(alignment: .leading, spacing: 16) {
                    Picker(NSLocalizedString("Flyer", comment: "Stunt position picker label"), selection: $selectedFlyerId) {
                        // Explicit type annotation prevents future refactoring issues
                        // when Core Data model changes or when the group is deleted
                        Text(NSLocalizedString("None", comment: "No selection option")).tag(nil as String?)
                        ForEach(athletes, id: \.objectID) { athlete in
                            Text(AthleteNameFormatter.displayName(for: athlete, among: athletes))
                                .tag(athlete.objectID.uriRepresentation().absoluteString as String?)
                                .disabled(isAthleteSelectedInOtherPosition(athlete.objectID.uriRepresentation().absoluteString, excluding: .flyer))
                        }
                    }
                    .pickerStyle(.menu)
                    .onChange(of: selectedFlyerId) { _, newId in
                        if let flyer = athlete(for: newId) {
                            groupName = flyer.name ?? NSLocalizedString("Unknown Flyer", comment: "Default group name when flyer is unknown")
                        } else {
                            groupName = NSLocalizedString("Select a Flyer", comment: "Default group name when no flyer selected")
                        }
                    }
                    
                    // Show warning if athlete is already assigned to another stunt group
                    PositionWarningView(
                        athlete: athlete(for: selectedFlyerId),
                        role: .flyer,
                        groups: nil
                    )
                    
                    Picker(NSLocalizedString("Spotter", comment: "Stunt position picker label"), selection: $selectedSpotterId) {
                        // Explicit type annotation prevents future refactoring issues
                        Text(NSLocalizedString("None", comment: "No selection option")).tag(nil as String?)
                        ForEach(athletes, id: \.objectID) { athlete in
                            Text(AthleteNameFormatter.displayName(for: athlete, among: athletes))
                                .tag(athlete.objectID.uriRepresentation().absoluteString as String?)
                                .disabled(isAthleteSelectedInOtherPosition(athlete.objectID.uriRepresentation().absoluteString, excluding: .spotter))
                        }
                    }
                    .pickerStyle(.menu)
                    
                    // Show warning if spotter is already assigned
                    PositionWarningView(
                        athlete: athlete(for: selectedSpotterId),
                        role: .spotter,
                        groups: nil
                    )
                    
                    Picker(NSLocalizedString("Main Base", comment: "Stunt position picker label"), selection: $selectedMainBaseId) {
                        // Explicit type annotation prevents future refactoring issues
                        Text(NSLocalizedString("None", comment: "No selection option")).tag(nil as String?)
                        ForEach(athletes, id: \.objectID) { athlete in
                            Text(AthleteNameFormatter.displayName(for: athlete, among: athletes))
                                .tag(athlete.objectID.uriRepresentation().absoluteString as String?)
                                .disabled(isAthleteSelectedInOtherPosition(athlete.objectID.uriRepresentation().absoluteString, excluding: .mainBase))
                        }
                    }
                    .pickerStyle(.menu)
                    
                    // Show warning if main base is already assigned
                    PositionWarningView(
                        athlete: athlete(for: selectedMainBaseId),
                        role: .mainBase,
                        groups: nil
                    )
                    
                    Picker(NSLocalizedString("Side Base", comment: "Stunt position picker label"), selection: $selectedSideBaseId) {
                        // Explicit type annotation prevents future refactoring issues
                        Text(NSLocalizedString("None", comment: "No selection option")).tag(nil as String?)
                        ForEach(athletes, id: \.objectID) { athlete in
                            Text(AthleteNameFormatter.displayName(for: athlete, among: athletes))
                                .tag(athlete.objectID.uriRepresentation().absoluteString as String?)
                                .disabled(isAthleteSelectedInOtherPosition(athlete.objectID.uriRepresentation().absoluteString, excluding: .sideBase))
                        }
                    }
                    .pickerStyle(.menu)
                    
                    // Show warning if side base is already assigned
                    PositionWarningView(
                        athlete: athlete(for: selectedSideBaseId),
                        role: .sideBase,
                        groups: nil
                    )
                    
                    Picker(NSLocalizedString("Front Spot", comment: "Stunt position picker label"), selection: $selectedFrontSpotId) {
                        // Explicit type annotation prevents future refactoring issues
                        Text(NSLocalizedString("None", comment: "No selection option")).tag(nil as String?)
                        ForEach(athletes, id: \.objectID) { athlete in
                            Text(AthleteNameFormatter.displayName(for: athlete, among: athletes))
                                .tag(athlete.objectID.uriRepresentation().absoluteString as String?)
                                .disabled(isAthleteSelectedInOtherPosition(athlete.objectID.uriRepresentation().absoluteString, excluding: .frontSpot))
                        }
                    }
                    .pickerStyle(.menu)
                    
                    // Show warning if front spot is already assigned
                    PositionWarningView(
                        athlete: athlete(for: selectedFrontSpotId),
                        role: .frontSpot,
                        groups: nil
                    )
                }
                .padding()
                
                Spacer()
            }
            .padding()
            .navigationTitle(NSLocalizedString("Add Stunt Group", comment: "Navigation title for adding stunt group"))
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                #if os(iOS)
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(NSLocalizedString("Cancel", comment: "Cancel button")) { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(isSaving ? NSLocalizedString("Saving...", comment: "Save button when saving") : NSLocalizedString("Save", comment: "Save button")) { saveStuntGroup() }
                        .disabled(!isFormValid || isSaving)
                }
                #else
                ToolbarItem(placement: .cancellationAction) {
                    Button(NSLocalizedString("Cancel", comment: "Cancel button")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(isSaving ? NSLocalizedString("Saving...", comment: "Save button when saving") : NSLocalizedString("Save", comment: "Save button")) { saveStuntGroup() }
                        .disabled(!isFormValid || isSaving)
                }
                #endif
        }
        .onAppear {
            // Athletes are automatically updated via @FetchRequest
        }
        .alert(NSLocalizedString("Save Error", comment: "Alert title for save errors"), isPresented: $showSaveError) {
            Button(NSLocalizedString("OK", comment: "Button to dismiss alert")) {
                showSaveError = false
                saveError = nil
            }
        } message: {
            Text(saveError ?? NSLocalizedString("An unknown error occurred while saving.", comment: "Default error message for save failures"))
        }
    }
    
    private func saveStuntGroup() {
        guard !isSaving else { return }
        
        isSaving = true
        saveError = nil
        
        stuntGroupViewModel.setTeam(team)
        stuntGroupViewModel.selectedFlyer = athlete(for: selectedFlyerId)
        stuntGroupViewModel.selectedSpotter = athlete(for: selectedSpotterId)
        stuntGroupViewModel.selectedMainBase = athlete(for: selectedMainBaseId)
        stuntGroupViewModel.selectedSideBase = athlete(for: selectedSideBaseId)
        stuntGroupViewModel.selectedFrontSpot = athlete(for: selectedFrontSpotId)
        stuntGroupViewModel.newStuntGroupName = groupName
        
        Task {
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
}

private func makeSampleTeam() -> NSManagedObject {
    let context = PersistenceController.shared.container.viewContext
    let entity = NSEntityDescription.entity(forEntityName: "Team", in: context)!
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
