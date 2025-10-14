import SwiftUI
import CoreData

struct EditStuntGroupView: View {
    let stuntGroup: StuntGroup
    let team: Team
    @EnvironmentObject var stuntGroupViewModel: StuntGroupViewModel
    @Environment(\.dismiss) private var dismiss
    @StateObject private var stuntGroupState: StuntGroupState
    
    // Safety net for deleted records
    @State private var hasInvalidData = false
    @State private var invalidDataMessage = ""
    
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
    
    // Cached data for performance
    @State private var cachedValidAthleteIDs: Set<NSManagedObjectID> = []
    @State private var cachedCurrentAssignment: StuntGroupValidationUtils.StuntGroupAssignment?
    
    init(stuntGroup: StuntGroup, team: Team) {
        self.stuntGroup = stuntGroup
        self.team = team
        self._stuntGroupState = StateObject(wrappedValue: StuntGroupState(from: stuntGroup))
        
        // Initialize @FetchRequest for athletes filtered by team
        self._athletesFetch = FetchRequest<Athlete>(
            sortDescriptors: [NSSortDescriptor(keyPath: \Athlete.name, ascending: true)],
            predicate: NSPredicate(format: "team == %@", team)
        )
    }
    
    
    
    // MARK: - Validation Methods
    
    /// Current assignment data for validation (cached for performance)
    private var currentAssignment: StuntGroupValidationUtils.StuntGroupAssignment {
        if let cached = cachedCurrentAssignment {
            return cached
        }
        
        let assignment = StuntGroupValidationUtils.StuntGroupAssignment(
            selectedFlyerId: stuntGroupState.selectedFlyerId?.uriRepresentation().absoluteString,
            selectedSpotterId: stuntGroupState.selectedSpotterId?.uriRepresentation().absoluteString,
            selectedMainBaseId: stuntGroupState.selectedMainBaseId?.uriRepresentation().absoluteString,
            selectedSideBaseId: stuntGroupState.selectedSideBaseId?.uriRepresentation().absoluteString,
            selectedFrontSpotId: stuntGroupState.selectedFrontSpotId?.uriRepresentation().absoluteString
        )
        cachedCurrentAssignment = assignment
        return assignment
    }
    
    /// Validates that no athlete is assigned to multiple positions
    private var hasDuplicateAssignments: Bool {
        StuntGroupValidationUtils.hasDuplicateAssignments(currentAssignment)
    }
    
    /// Validates that all required fields are filled and no duplicates exist
    private var isFormValid: Bool {
        StuntGroupValidationUtils.isFormValid(
            selectedFlyerId: currentAssignment.selectedFlyerId,
            selectedSpotterId: currentAssignment.selectedSpotterId,
            selectedMainBaseId: currentAssignment.selectedMainBaseId,
            selectedSideBaseId: currentAssignment.selectedSideBaseId,
            selectedFrontSpotId: currentAssignment.selectedFrontSpotId
        )
    }
    
    /// Gets a list of duplicate assignments for user feedback
    private var duplicateAssignmentsMessage: String {
        StuntGroupValidationUtils.duplicateAssignmentsMessage(
            currentAssignment,
            athleteLookup: { id in
                // Convert string back to NSManagedObjectID for lookup with error handling
                guard let url = URL(string: id) else {
                    print("Warning: Invalid URL string for athlete ID: \(id)")
                    return nil
                }
                
                guard let objectID = PersistenceController.shared.container.persistentStoreCoordinator.managedObjectID(forURIRepresentation: url) else {
                    print("Warning: Could not create ObjectID from URL: \(url)")
                    return nil
                }
                
                return safeAthlete(for: objectID)
            }
        )
    }
    
    
    // MARK: - Safety Net Methods
    
    /// Validates that all stored NSManagedObjectIDs still reference valid objects
    private func validateStoredObjectIDs() {
        var invalidIDs: [String] = []
        
        // Update cached valid IDs
        updateCachedValidIDs()
        
        // Check each stored ID against current athletes using cached valid IDs
        let allStoredIDs = [
            stuntGroupState.selectedFlyerId,
            stuntGroupState.selectedSpotterId,
            stuntGroupState.selectedMainBaseId,
            stuntGroupState.selectedSideBaseId,
            stuntGroupState.selectedFrontSpotId
        ]
        
        for (index, id) in allStoredIDs.enumerated() {
            if let id = id, !cachedValidAthleteIDs.contains(id) {
                invalidIDs.append(AppConstants.StuntPositions.names[index])
            }
        }
        
        if !invalidIDs.isEmpty {
            hasInvalidData = true
            invalidDataMessage = NSLocalizedString("Some athletes have been deleted: \(invalidIDs.joined(separator: ", ")). Please reselect them.", comment: "Message when athletes are deleted")
            
            // Reset invalid IDs to nil
            resetInvalidIDs(cachedValidAthleteIDs)
        } else {
            hasInvalidData = false
            invalidDataMessage = ""
        }
    }
    
    /// Safely gets an athlete by ID with validation
    private func safeAthlete(for id: NSManagedObjectID?) -> Athlete? {
        guard let id = id else { return nil }
        
        // Use cached valid IDs for performance
        guard cachedValidAthleteIDs.contains(id) else {
            // ID is no longer valid, reset it synchronously
            resetSpecificID(id)
            return nil
        }
        
        return athletes.first { CoreDataSafetyUtils.safeGetObjectID($0) == id }
    }
    
    
    // MARK: - Helper Methods
    
    /// Updates cached valid athlete IDs
    private func updateCachedValidIDs() {
        cachedValidAthleteIDs = Set(athletes.compactMap { CoreDataSafetyUtils.safeGetObjectID($0) })
    }
    
    /// Resets invalid IDs to nil
    private func resetInvalidIDs(_ validIDs: Set<NSManagedObjectID>) {
        if let id = stuntGroupState.selectedFlyerId, !validIDs.contains(id) { stuntGroupState.selectedFlyerId = nil }
        if let id = stuntGroupState.selectedSpotterId, !validIDs.contains(id) { stuntGroupState.selectedSpotterId = nil }
        if let id = stuntGroupState.selectedMainBaseId, !validIDs.contains(id) { stuntGroupState.selectedMainBaseId = nil }
        if let id = stuntGroupState.selectedSideBaseId, !validIDs.contains(id) { stuntGroupState.selectedSideBaseId = nil }
        if let id = stuntGroupState.selectedFrontSpotId, !validIDs.contains(id) { stuntGroupState.selectedFrontSpotId = nil }
        
        // Clear cached assignment when IDs change
        cachedCurrentAssignment = nil
    }
    
    /// Resets a specific ID to nil
    private func resetSpecificID(_ id: NSManagedObjectID) {
        if stuntGroupState.selectedFlyerId == id { stuntGroupState.selectedFlyerId = nil }
        if stuntGroupState.selectedSpotterId == id { stuntGroupState.selectedSpotterId = nil }
        if stuntGroupState.selectedMainBaseId == id { stuntGroupState.selectedMainBaseId = nil }
        if stuntGroupState.selectedSideBaseId == id { stuntGroupState.selectedSideBaseId = nil }
        if stuntGroupState.selectedFrontSpotId == id { stuntGroupState.selectedFrontSpotId = nil }
        
        // Clear cached assignment when IDs change
        cachedCurrentAssignment = nil
    }
    
    var body: some View {
        VStack(spacing: 20) {
                // Safety net warning for deleted records
                if hasInvalidData {
                    HStack {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundColor(.red)
                        Text(invalidDataMessage)
                            .font(.caption)
                            .foregroundColor(.red)
                        Spacer()
                        Button(NSLocalizedString("Dismiss", comment: "Button to dismiss warning")) {
                            hasInvalidData = false
                        }
                        .font(.caption)
                        .foregroundColor(.blue)
                    }
                    .padding()
                    .background(Color.red.opacity(0.1))
                    .cornerRadius(8)
                }
                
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
                
                VStack(alignment: .leading, spacing: 8) {
                    Text(NSLocalizedString("Group Name: \(stuntGroupState.groupName)", comment: "Group name display"))
                        .font(.headline)
                        .foregroundColor(.blue)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding()
                .background(Color.gray.opacity(0.1))
                .cornerRadius(10)
                
                StuntPositionPickersView(
                    athletes: athletes,
                    selectedFlyerId: $stuntGroupState.selectedFlyerId,
                    selectedSpotterId: $stuntGroupState.selectedSpotterId,
                    selectedMainBaseId: $stuntGroupState.selectedMainBaseId,
                    selectedSideBaseId: $stuntGroupState.selectedSideBaseId,
                    selectedFrontSpotId: $stuntGroupState.selectedFrontSpotId,
                    groupName: $stuntGroupState.groupName,
                    safeAthlete: safeAthlete(for:),
                    isAthleteSelectedInOtherPosition: stuntGroupState.isAthleteSelectedInOtherPosition(_:excluding:)
                )
                .padding()
                
                Spacer()
            }
        .padding()
        .navigationTitle(NSLocalizedString("Edit Stunt Group", comment: "Navigation title for editing stunt group"))
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            validateStoredObjectIDs()
        }
        .onChange(of: athletes) { _ in
            // Clear cached data when athletes change
            cachedValidAthleteIDs = []
            cachedCurrentAssignment = nil
            
            // Defer validation to avoid modifying state during view update
            Task { @MainActor in
                validateStoredObjectIDs()
            }
        }
        .alert(NSLocalizedString("Save Error", comment: "Alert title for save errors"), isPresented: $showSaveError) {
            Button(NSLocalizedString("OK", comment: "Button to dismiss alert")) {
                showSaveError = false
                saveError = nil
            }
        } message: {
            Text(saveError ?? NSLocalizedString("An unknown error occurred while saving.", comment: "Default error message for save failures"))
        }
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button(NSLocalizedString("Cancel", comment: "Cancel button")) {
                    dismiss()
                }
            }
            
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(isSaving ? NSLocalizedString("Saving...", comment: "Save button when saving") : NSLocalizedString("Save", comment: "Save button")) {
                    saveStuntGroup()
                }
                .disabled(!isFormValid || isSaving)
            }
        }
    }
    
    private func saveStuntGroup() {
        guard !isSaving else { return }
        
        isSaving = true
        saveError = nil
        
        Task {
            do {
                try await stuntGroupViewModel.updateStuntGroup(
                    stuntGroup,
                    name: stuntGroupState.groupName,
                    flyer: safeAthlete(for: stuntGroupState.selectedFlyerId),
                    spotter: safeAthlete(for: stuntGroupState.selectedSpotterId),
                    mainBase: safeAthlete(for: stuntGroupState.selectedMainBaseId),
                    sideBase: safeAthlete(for: stuntGroupState.selectedSideBaseId),
                    frontSpot: safeAthlete(for: stuntGroupState.selectedFrontSpotId)
                )
                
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

#Preview {
    let context = PersistenceController.shared.container.viewContext
    let team = Team(context: context)
    team.id = UUID()
    team.name = NSLocalizedString("Sample Team", comment: "Sample team name for preview")
    team.createdDate = Date()
    
    let stuntGroup = StuntGroup(context: context)
    stuntGroup.id = UUID()
    stuntGroup.name = "Group 1"
    stuntGroup.createdDate = Date()
    stuntGroup.team = team
    
    return EditStuntGroupView(stuntGroup: stuntGroup, team: team)
        .environmentObject(AppStateManager.shared.stuntGroupViewModel)
}
