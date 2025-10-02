import SwiftUI
import CoreData

struct EditStuntGroupView: View {
    let stuntGroup: StuntGroup
    let team: Team
    @EnvironmentObject var stuntGroupViewModel: StuntGroupViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var groupName: String
    // Core Data object IDs - can be nil when athletes are deleted
    // Explicit NSManagedObjectID? type ensures SwiftUI picker type safety
    @State private var selectedFlyerId: NSManagedObjectID?
    @State private var selectedSpotterId: NSManagedObjectID?
    @State private var selectedMainBaseId: NSManagedObjectID?
    @State private var selectedSideBaseId: NSManagedObjectID?
    @State private var selectedFrontSpotId: NSManagedObjectID?
    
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
    
    init(stuntGroup: StuntGroup, team: Team) {
        self.stuntGroup = stuntGroup
        self.team = team
        self._groupName = State(initialValue: stuntGroup.name ?? "")
        
        // Safely extract object IDs with validation to prevent crashes
        self._selectedFlyerId = State(initialValue: CoreDataSafetyUtils.safeGetObjectID(stuntGroup.flyer))
        self._selectedSpotterId = State(initialValue: CoreDataSafetyUtils.safeGetObjectID(stuntGroup.spotter))
        self._selectedMainBaseId = State(initialValue: CoreDataSafetyUtils.safeGetObjectID(stuntGroup.mainBase))
        self._selectedSideBaseId = State(initialValue: CoreDataSafetyUtils.safeGetObjectID(stuntGroup.sideBase))
        self._selectedFrontSpotId = State(initialValue: CoreDataSafetyUtils.safeGetObjectID(stuntGroup.frontSpot))
        
        // Initialize @FetchRequest for athletes filtered by team
        self._athletesFetch = FetchRequest<Athlete>(
            sortDescriptors: [NSSortDescriptor(keyPath: \Athlete.name, ascending: true)],
            predicate: NSPredicate(format: "team == %@", team)
        )
    }
    
    private func athlete(for id: NSManagedObjectID?) -> Athlete? {
        guard let id else { return nil }
        return athletes.first { $0.objectID == id }
    }
    
    // MARK: - Data Loading Methods
    // Note: Athletes are now automatically updated via @FetchRequest
    
    // MARK: - Validation Methods
    
    /// Validates that no athlete is assigned to multiple positions
    private var hasDuplicateAssignments: Bool {
        return StuntGroupValidationUtils.hasDuplicateAssignments(
            selectedFlyerId: selectedFlyerId?.uriRepresentation().absoluteString,
            selectedSpotterId: selectedSpotterId?.uriRepresentation().absoluteString,
            selectedMainBaseId: selectedMainBaseId?.uriRepresentation().absoluteString,
            selectedSideBaseId: selectedSideBaseId?.uriRepresentation().absoluteString,
            selectedFrontSpotId: selectedFrontSpotId?.uriRepresentation().absoluteString
        )
    }
    
    /// Validates that all required fields are filled and no duplicates exist
    private var isFormValid: Bool {
        let assignment = StuntGroupValidationUtils.StuntGroupAssignment(
            selectedFlyerId: selectedFlyerId?.uriRepresentation().absoluteString,
            selectedSpotterId: selectedSpotterId?.uriRepresentation().absoluteString,
            selectedMainBaseId: selectedMainBaseId?.uriRepresentation().absoluteString,
            selectedSideBaseId: selectedSideBaseId?.uriRepresentation().absoluteString,
            selectedFrontSpotId: selectedFrontSpotId?.uriRepresentation().absoluteString
        )
        return StuntGroupValidationUtils.isFormValid(
            selectedFlyerId: selectedFlyerId?.uriRepresentation().absoluteString,
            selectedSpotterId: selectedSpotterId?.uriRepresentation().absoluteString,
            selectedMainBaseId: selectedMainBaseId?.uriRepresentation().absoluteString,
            selectedSideBaseId: selectedSideBaseId?.uriRepresentation().absoluteString,
            selectedFrontSpotId: selectedFrontSpotId?.uriRepresentation().absoluteString
        )
    }
    
    /// Gets a list of duplicate assignments for user feedback
    private var duplicateAssignmentsMessage: String {
        let assignment = StuntGroupValidationUtils.StuntGroupAssignment(
            selectedFlyerId: selectedFlyerId?.uriRepresentation().absoluteString,
            selectedSpotterId: selectedSpotterId?.uriRepresentation().absoluteString,
            selectedMainBaseId: selectedMainBaseId?.uriRepresentation().absoluteString,
            selectedSideBaseId: selectedSideBaseId?.uriRepresentation().absoluteString,
            selectedFrontSpotId: selectedFrontSpotId?.uriRepresentation().absoluteString
        )
        return StuntGroupValidationUtils.duplicateAssignmentsMessage(
            assignment,
            athleteLookup: { id in
                // Convert string back to NSManagedObjectID for lookup
                guard let url = URL(string: id),
                      let objectID = PersistenceController.shared.container.persistentStoreCoordinator.managedObjectID(forURIRepresentation: url) else {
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
        
        // Check each stored ID against current athletes using safe object ID access
        let allStoredIDs = [selectedFlyerId, selectedSpotterId, selectedMainBaseId, selectedSideBaseId, selectedFrontSpotId]
        let validIDs = Set(athletes.compactMap { CoreDataSafetyUtils.safeGetObjectID($0) })
        
        for (index, id) in allStoredIDs.enumerated() {
            if let id = id, !validIDs.contains(id) {
                let positionNames = [
                    NSLocalizedString("Flyer", comment: "Stunt position name"),
                    NSLocalizedString("Spotter", comment: "Stunt position name"),
                    NSLocalizedString("Main Base", comment: "Stunt position name"),
                    NSLocalizedString("Side Base", comment: "Stunt position name"),
                    NSLocalizedString("Front Spot", comment: "Stunt position name")
                ]
                invalidIDs.append(positionNames[index])
            }
        }
        
        if !invalidIDs.isEmpty {
            hasInvalidData = true
            invalidDataMessage = "Some athletes have been deleted: \(invalidIDs.joined(separator: ", ")). Please reselect them."
            
            // Reset invalid IDs to nil
            if selectedFlyerId != nil && !validIDs.contains(selectedFlyerId!) {
                selectedFlyerId = nil
            }
            if selectedSpotterId != nil && !validIDs.contains(selectedSpotterId!) {
                selectedSpotterId = nil
            }
            if selectedMainBaseId != nil && !validIDs.contains(selectedMainBaseId!) {
                selectedMainBaseId = nil
            }
            if selectedSideBaseId != nil && !validIDs.contains(selectedSideBaseId!) {
                selectedSideBaseId = nil
            }
            if selectedFrontSpotId != nil && !validIDs.contains(selectedFrontSpotId!) {
                selectedFrontSpotId = nil
            }
        } else {
            hasInvalidData = false
            invalidDataMessage = ""
        }
    }
    
    /// Safely gets an athlete by ID with validation
    private func safeAthlete(for id: NSManagedObjectID?) -> Athlete? {
        guard let id = id else { return nil }
        
        // First check if the ID is still valid using safe object ID access
        let validIDs = Set(athletes.compactMap { CoreDataSafetyUtils.safeGetObjectID($0) })
        guard validIDs.contains(id) else {
            // ID is no longer valid, reset it
            DispatchQueue.main.async {
                if selectedFlyerId == id { selectedFlyerId = nil }
                if selectedSpotterId == id { selectedSpotterId = nil }
                if selectedMainBaseId == id { selectedMainBaseId = nil }
                if selectedSideBaseId == id { selectedSideBaseId = nil }
                if selectedFrontSpotId == id { selectedFrontSpotId = nil }
            }
            return nil
        }
        
        return athletes.first { CoreDataSafetyUtils.safeGetObjectID($0) == id }
    }
    
    /// Checks if an athlete is already selected in any other position within this stunt group
    private func isAthleteSelectedInOtherPosition(_ athleteId: NSManagedObjectID?, excluding: StuntRole) -> Bool {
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
                    Text("Group Name: \(groupName)")
                        .font(.headline)
                        .foregroundColor(.blue)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding()
                .background(Color.gray.opacity(0.1))
                .cornerRadius(10)
                
                VStack(alignment: .leading, spacing: 16) {
                    Picker(NSLocalizedString("Flyer", comment: "Stunt position picker label"), selection: $selectedFlyerId) {
                        // Explicit type annotation prevents future refactoring issues
                        // when Core Data model changes or when the group is deleted
                        Text(NSLocalizedString("None", comment: "No selection option")).tag(nil as NSManagedObjectID?)
                        ForEach(athletes, id: \.objectID) { athlete in
                            Text(AthleteNameFormatter.displayName(for: athlete, among: athletes))
                                .tag(athlete.objectID as NSManagedObjectID?)
                                .disabled(isAthleteSelectedInOtherPosition(athlete.objectID, excluding: .flyer))
                        }
                    }
                    .pickerStyle(.menu)
                    .onChange(of: selectedFlyerId) { _, newId in
                        if let flyer = safeAthlete(for: newId) {
                            groupName = flyer.name ?? NSLocalizedString("Unknown Flyer", comment: "Default group name when flyer is unknown")
                        } else {
                            groupName = NSLocalizedString("Select a Flyer", comment: "Default group name when no flyer selected")
                        }
                    }
                    
                    // Show warning if athlete is already assigned to another stunt group
                    PositionWarningView(
                        athlete: safeAthlete(for: selectedFlyerId),
                        role: .flyer,
                        groups: nil
                    )
                    
                    Picker(NSLocalizedString("Spotter", comment: "Stunt position picker label"), selection: $selectedSpotterId) {
                        // Explicit type annotation prevents future refactoring issues
                        Text(NSLocalizedString("None", comment: "No selection option")).tag(nil as NSManagedObjectID?)
                        ForEach(athletes, id: \.objectID) { athlete in
                            Text(AthleteNameFormatter.displayName(for: athlete, among: athletes))
                                .tag(athlete.objectID as NSManagedObjectID?)
                                .disabled(isAthleteSelectedInOtherPosition(athlete.objectID, excluding: .spotter))
                        }
                    }
                    .pickerStyle(.menu)
                    
                    // Show warning if spotter is already assigned to another stunt group
                    PositionWarningView(
                        athlete: safeAthlete(for: selectedSpotterId),
                        role: .spotter,
                        groups: nil
                    )
                    
                    Picker(NSLocalizedString("Main Base", comment: "Stunt position picker label"), selection: $selectedMainBaseId) {
                        // Explicit type annotation prevents future refactoring issues
                        Text(NSLocalizedString("None", comment: "No selection option")).tag(nil as NSManagedObjectID?)
                        ForEach(athletes, id: \.objectID) { athlete in
                            Text(AthleteNameFormatter.displayName(for: athlete, among: athletes))
                                .tag(athlete.objectID as NSManagedObjectID?)
                                .disabled(isAthleteSelectedInOtherPosition(athlete.objectID, excluding: .mainBase))
                        }
                    }
                    .pickerStyle(.menu)
                    
                    // Show warning if main base is already assigned to another stunt group
                    PositionWarningView(
                        athlete: safeAthlete(for: selectedMainBaseId),
                        role: .mainBase,
                        groups: nil
                    )
                    
                    Picker(NSLocalizedString("Side Base", comment: "Stunt position picker label"), selection: $selectedSideBaseId) {
                        // Explicit type annotation prevents future refactoring issues
                        Text(NSLocalizedString("None", comment: "No selection option")).tag(nil as NSManagedObjectID?)
                        ForEach(athletes, id: \.objectID) { athlete in
                            Text(AthleteNameFormatter.displayName(for: athlete, among: athletes))
                                .tag(athlete.objectID as NSManagedObjectID?)
                                .disabled(isAthleteSelectedInOtherPosition(athlete.objectID, excluding: .sideBase))
                        }
                    }
                    .pickerStyle(.menu)
                    
                    // Show warning if side base is already assigned to another stunt group
                    PositionWarningView(
                        athlete: safeAthlete(for: selectedSideBaseId),
                        role: .sideBase,
                        groups: nil
                    )
                    
                    Picker(NSLocalizedString("Front Spot", comment: "Stunt position picker label"), selection: $selectedFrontSpotId) {
                        // Explicit type annotation prevents future refactoring issues
                        Text(NSLocalizedString("None", comment: "No selection option")).tag(nil as NSManagedObjectID?)
                        ForEach(athletes, id: \.objectID) { athlete in
                            Text(AthleteNameFormatter.displayName(for: athlete, among: athletes))
                                .tag(athlete.objectID as NSManagedObjectID?)
                                .disabled(isAthleteSelectedInOtherPosition(athlete.objectID, excluding: .frontSpot))
                        }
                    }
                    .pickerStyle(.menu)
                    
                    // Show warning if front spot is already assigned to another stunt group
                    PositionWarningView(
                        athlete: safeAthlete(for: selectedFrontSpotId),
                        role: .frontSpot,
                        groups: nil
                    )
                }
                .padding()
                
                Spacer()
            }
        .padding()
        .navigationTitle(NSLocalizedString("Edit Stunt Group", comment: "Navigation title for editing stunt group"))
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            validateStoredObjectIDs()
        }
        .onChange(of: athletes) { _, _ in
            validateStoredObjectIDs()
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
        .navigationBarTitleDisplayMode(.inline)
    }
    
    private func saveStuntGroup() {
        guard !isSaving else { return }
        
        isSaving = true
        saveError = nil
        
        Task {
            do {
                try await stuntGroupViewModel.updateStuntGroup(
                    stuntGroup,
                    name: groupName,
                    flyer: safeAthlete(for: selectedFlyerId),
                    spotter: safeAthlete(for: selectedSpotterId),
                    mainBase: safeAthlete(for: selectedMainBaseId),
                    sideBase: safeAthlete(for: selectedSideBaseId),
                    frontSpot: safeAthlete(for: selectedFrontSpotId)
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
        .environmentObject(StuntGroupViewModel())
}
