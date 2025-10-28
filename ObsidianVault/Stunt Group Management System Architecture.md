# Stunt Group Management System Architecture

*Last Updated: 2025-01-27*
*Current Implementation: Enhanced Stunt Group Management with Dynamic Creation, Validation, and Simplified Service Layer*

## Overview

The Stunt Group Management system provides comprehensive stunt group creation, editing, and management capabilities. The system features dynamic stunt group creation, position-based athlete assignments, and integrated validation to ensure proper stunt group configurations.

## Architecture Components

### Core Stunt Group Management Files

```
Features/StuntGroupManagement/
├── Views/
│   ├── StuntGroupManagementView.swift
│   ├── AddStuntGroupView.swift
│   ├── EditStuntGroupView.swift
│   └── StuntGroupRowView.swift
├── ViewModels/
│   ├── StuntGroupViewModel.swift
│   └── StuntGroupState.swift
└── Data/
    └── StuntGroupModels.swift
```

### Service Layer

```
Core/Services/
├── StuntGroupService.swift
└── Protocols/
    └── DataServiceProtocol.swift
```

### Validation Utilities

```
Core/Utilities/Validation/
└── StuntGroupValidationUtils.swift
```

## Core Data Integration

### StuntGroup Entity

```swift
// StuntGroup entity properties
- id: UUID (primary identifier)
- name: String (stunt group name)
- createdDate: Date (creation date)
- team: Team (relationship)
- flyer: Athlete (relationship)
- spotter: Athlete (relationship)
- mainBase: Athlete (relationship)
- sideBase: Athlete (relationship)
- frontSpot: Athlete (relationship)
- skills: Set<Skill> (many-to-many relationship)
```

### Athlete Entity (Stunt Group Relationships)

```swift
// Athlete entity stunt group relationships
- stuntGroupsAsFlyer: Set<StuntGroup> (one-to-many relationship)
- stuntGroupsAsSpotter: Set<StuntGroup> (one-to-many relationship)
- stuntGroupsAsMainBase: Set<StuntGroup> (one-to-many relationship)
- stuntGroupsAsSideBase: Set<StuntGroup> (one-to-many relationship)
- stuntGroupsAsFrontSpot: Set<StuntGroup> (one-to-many relationship)
```

## Stunt Group ViewModel

### StuntGroupViewModel.swift

```swift
@MainActor
final class StuntGroupViewModel: BaseViewModelImpl {
    @Published var newStuntGroupName = ""
    
    // Cached data to avoid repeated fetches
    @Published var stuntGroups: [StuntGroup] = []
    @Published var athletes: [Athlete] = []
    @Published var isDataLoaded = false
    
    private var team: Team?
    
    // Cache management
    private var lastTeamID: UUID?
    private var cacheTimestamp: Date?
    private let cacheValidityDuration: TimeInterval
    
    init(cacheValidityDuration: TimeInterval = 30.0) {
        self.cacheValidityDuration = cacheValidityDuration
        super.init()
    }
    
    func setTeam(_ team: Team) {
        self.team = team
        
        // Check if we need to refresh data
        if lastTeamID != team.id || shouldRefreshCache() {
            loadDataForTeam(team)
        }
    }
    
    private func shouldRefreshCache() -> Bool {
        guard let timestamp = cacheTimestamp else { return true }
        return Date().timeIntervalSince(timestamp) > cacheValidityDuration
    }
    
    private func loadDataForTeam(_ team: Team) {
        Task {
            await loadStuntGroups(for: team)
            await loadAthletes(for: team)
            
            await MainActor.run {
                self.isDataLoaded = true
                self.lastTeamID = team.id
                self.cacheTimestamp = Date()
            }
        }
    }
    
    /// Create a new stunt group
    func createStuntGroup(
        flyer: Athlete?,
        spotter: Athlete?,
        mainBase: Athlete?,
        sideBase: Athlete?,
        frontSpot: Athlete?,
        groupName: String? = nil
    ) async throws {
        guard let team = team else {
            throw StuntGroupError.noTeamSelected
        }
        
        let finalGroupName = groupName ?? newStuntGroupName
        if let validationError = validateNotEmpty(finalGroupName, fieldName: "Stunt group name") {
            throw StuntGroupError.validationFailed(validationError)
        }
        
        _ = try await coreDataService.performInBackgroundAndSave { context in
            let stuntGroup = StuntGroup(context: context)
            stuntGroup.id = UUID()
            stuntGroup.name = finalGroupName
            stuntGroup.createdDate = Date()
            stuntGroup.team = context.object(with: team.objectID) as? Team

            // Assign athletes to positions
            self.setPositions(stuntGroup, flyer: flyer, spotter: spotter, mainBase: mainBase, sideBase: sideBase, frontSpot: frontSpot, in: context)

            return stuntGroup
        }
        
        // Update UI on main thread
        await MainActor.run {
            self.resetForm()
            self.forceRefresh() // Force refresh to show new group
        }
    }
    
    /// Delete a stunt group
    func deleteStuntGroup(_ stuntGroup: StuntGroup) async {
        await performCoreDataOperationAndSave(
            operation: { context in
                guard let stuntGroupInContext = context.object(with: stuntGroup.objectID) as? StuntGroup else { return () }
                context.delete(stuntGroupInContext)
                return ()
            },
            onSuccess: { _ in
                self.forceRefresh() // Force refresh to remove deleted group
            }
        )
    }
    
    /// Update a stunt group's name and athlete positions
    func updateStuntGroup(
        _ stuntGroup: StuntGroup,
        name: String,
        flyer: Athlete?,
        spotter: Athlete?,
        mainBase: Athlete?,
        sideBase: Athlete?,
        frontSpot: Athlete?
    ) async throws {
        try await coreDataService.performInBackgroundAndSave { context in
            guard let stuntGroupInContext = context.object(with: stuntGroup.objectID) as? StuntGroup else {
                throw StuntGroupError.coreDataError(NSError(domain: "StuntGroupViewModel", code: 100, userInfo: [NSLocalizedDescriptionKey: "Failed to find stunt group in context"]))
            }
            
            stuntGroupInContext.name = name
            
            // Clear existing positions
            stuntGroupInContext.flyer = nil
            stuntGroupInContext.spotter = nil
            stuntGroupInContext.mainBase = nil
            stuntGroupInContext.sideBase = nil
            stuntGroupInContext.frontSpot = nil
            
            // Set new positions
            self.setPositions(stuntGroupInContext, flyer: flyer, spotter: spotter, mainBase: mainBase, sideBase: sideBase, frontSpot: frontSpot, in: context)
        }
        
        await MainActor.run {
            self.forceRefresh()
        }
    }
    
    /// Create dynamic stunt group for skill attempts
    func createDynamicStuntGroupForAttempt(
        skill: Skill,
        attemptNumber: Int,
        team: Team,
        flyer: Athlete?,
        spotter: Athlete?,
        mainBase: Athlete?,
        sideBase: Athlete?,
        frontSpot: Athlete?,
        context: NSManagedObjectContext
    ) async {
        await performCoreDataOperationAndSave(
            operation: { backgroundContext in
                guard let skillInContext = backgroundContext.object(with: skill.objectID) as? Skill else {
                    throw StuntGroupError.coreDataError(NSError(domain: "StuntGroupViewModel", code: 200, userInfo: [NSLocalizedDescriptionKey: "Failed to find skill in context"]))
                }
                guard let teamInContext = backgroundContext.object(with: team.objectID) as? Team else {
                    throw StuntGroupError.coreDataError(NSError(domain: "StuntGroupViewModel", code: 201, userInfo: [NSLocalizedDescriptionKey: "Failed to find team in context"]))
                }
                
                // Create new stunt group with generated name
                let stuntGroup = StuntGroup(context: backgroundContext)
                stuntGroup.id = UUID()
                stuntGroup.name = StuntGroupNamingUtils.generateName(for: skillInContext.name ?? "Stunt")
                stuntGroup.createdDate = Date()
                stuntGroup.team = teamInContext
                
                // Add stunt group to skill's stunt groups
                skillInContext.addToStuntGroups(stuntGroup)
                
                // Assign athletes to positions
                self.setPositions(
                    stuntGroup,
                    flyer: flyer,
                    spotter: spotter,
                    mainBase: mainBase,
                    sideBase: sideBase,
                    frontSpot: frontSpot,
                    in: backgroundContext
                )
                
                return stuntGroup
            },
            onSuccess: { (_: StuntGroup) in
                self.forceRefresh()
            }
        )
    }
}
```

## Stunt Group State Management

### StuntGroupState.swift

```swift
@MainActor
class StuntGroupState: ObservableObject {
    static let defaultGroupName = NSLocalizedString("Select a Flyer", comment: "Default group name when no flyer selected")
    private static let unknownFlyerName = NSLocalizedString("Unknown Flyer", comment: "Default group name when flyer is unknown")
    
    @Published var selectedFlyerId: NSManagedObjectID?
    @Published var selectedSpotterId: NSManagedObjectID?
    @Published var selectedMainBaseId: NSManagedObjectID?
    @Published var selectedSideBaseId: NSManagedObjectID?
    @Published var selectedFrontSpotId: NSManagedObjectID?
    @Published var groupName: String = StuntGroupState.defaultGroupName
    
    // MARK: - Computed Properties
    
    var hasAnyAssignments: Bool {
        selectedFlyerId != nil ||
        selectedSpotterId != nil ||
        selectedMainBaseId != nil ||
        selectedSideBaseId != nil ||
        selectedFrontSpotId != nil
    }
    
    var allSelectedIds: Set<NSManagedObjectID> {
        Set([
            selectedFlyerId,
            selectedSpotterId,
            selectedMainBaseId,
            selectedSideBaseId,
            selectedFrontSpotId
        ].compactMap { $0 })
    }
    
    // MARK: - Methods
    
    func clearAllSelections() {
        selectedFlyerId = nil
        selectedSpotterId = nil
        selectedMainBaseId = nil
        selectedSideBaseId = nil
        selectedFrontSpotId = nil
        groupName = StuntGroupState.defaultGroupName
    }
    
    func isAthleteSelectedInOtherPosition(_ athleteId: NSManagedObjectID?, excluding role: StuntRole) -> Bool {
        guard let athleteId = athleteId else { return false }
        
        switch role {
        case .flyer:
            return selectedSpotterId == athleteId || selectedMainBaseId == athleteId || selectedSideBaseId == athleteId || selectedFrontSpotId == athleteId
        case .spotter:
            return selectedFlyerId == athleteId || selectedMainBaseId == athleteId || selectedSideBaseId == athleteId || selectedFrontSpotId == athleteId
        case .mainBase:
            return selectedFlyerId == athleteId || selectedSpotterId == athleteId || selectedSideBaseId == athleteId || selectedFrontSpotId == athleteId
        case .sideBase:
            return selectedFlyerId == athleteId || selectedSpotterId == athleteId || selectedMainBaseId == athleteId || selectedFrontSpotId == athleteId
        case .frontSpot:
            return selectedFlyerId == athleteId || selectedSpotterId == athleteId || selectedMainBaseId == athleteId || selectedSideBaseId == athleteId
        }
    }
    
    func updateGroupName() {
        if let flyerId = selectedFlyerId {
            // Update group name based on selected flyer
            groupName = "Group with \(getAthleteName(for: flyerId))"
        } else {
            groupName = StuntGroupState.defaultGroupName
        }
    }
    
    private func getAthleteName(for athleteId: NSManagedObjectID) -> String {
        // Implementation to get athlete name from ID
        return "Athlete"
    }
}

enum StuntRole: String, CaseIterable {
    case flyer = "flyer"
    case spotter = "spotter"
    case mainBase = "mainBase"
    case sideBase = "sideBase"
    case frontSpot = "frontSpot"
}
```

## Stunt Group Management Views

### StuntGroupManagementView.swift

```swift
struct StuntGroupManagementView: View {
    let team: Team
    @EnvironmentObject var stuntGroupViewModel: StuntGroupViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var showingAddStuntGroup = false
    
    var body: some View {
        VStack {
            if stuntGroupViewModel.isLoading {
                VStack(spacing: 16) {
                    ProgressView()
                        .scaleEffect(1.2)
                    Text("Loading stunt groups...")
                        .font(.body)
                        .foregroundColor(.secondary)
                }
                .padding(.vertical, 48)
            } else if stuntGroupViewModel.getCachedStuntGroups(for: team).isEmpty {
                VStack(spacing: 20) {
                    Image(systemName: "person.3.fill")
                        .font(.system(size: 60))
                        .foregroundColor(.gray)
                    
                    Text("No Stunt Groups")
                        .font(.title2)
                        .fontWeight(.semibold)
                    
                    Text("Create stunt groups to organize your athletes for stunting")
                        .font(.body)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                    
                    Button("Add Stunt Group") {
                        showingAddStuntGroup = true
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding()
            } else {
                // Stunt Groups List
                List {
                    ForEach(stuntGroupViewModel.getCachedStuntGroups(for: team), id: \.objectID) { stuntGroup in
                        StuntGroupRowView(
                            stuntGroup: stuntGroup,
                            onEdit: {
                                // Handle edit action
                            },
                            onDelete: {
                                Task {
                                    await stuntGroupViewModel.deleteStuntGroup(stuntGroup)
                                }
                            }
                        )
                    }
                }
                .listStyle(.plain)
            }
        }
        .navigationTitle("Stunt Groups")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("Add Group") {
                    showingAddStuntGroup = true
                }
            }
        }
        .sheet(isPresented: $showingAddStuntGroup) {
            AddStuntGroupView(team: team) {
                showingAddStuntGroup = false
            }
        }
    }
}
```

### AddStuntGroupView.swift

```swift
struct AddStuntGroupView: View {
    let team: Team
    let onSave: () -> Void
    
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var stuntGroupViewModel: StuntGroupViewModel
    @StateObject private var stuntGroupState = StuntGroupState()
    
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var showingErrorAlert = false
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                // Group Name Input
                VStack(alignment: .leading, spacing: 8) {
                    Text("Group Name")
                        .font(.headline)
                    TextField("Enter group name", text: $stuntGroupState.groupName)
                        .textFieldStyle(.roundedBorder)
                }
                
                // Position Assignments
                VStack(alignment: .leading, spacing: 16) {
                    Text("Position Assignments")
                        .font(.headline)
                    
                    PositionAssignmentView(
                        role: .flyer,
                        selectedAthleteId: $stuntGroupState.selectedFlyerId,
                        team: team,
                        stuntGroupState: stuntGroupState
                    )
                    
                    PositionAssignmentView(
                        role: .spotter,
                        selectedAthleteId: $stuntGroupState.selectedSpotterId,
                        team: team,
                        stuntGroupState: stuntGroupState
                    )
                    
                    PositionAssignmentView(
                        role: .mainBase,
                        selectedAthleteId: $stuntGroupState.selectedMainBaseId,
                        team: team,
                        stuntGroupState: stuntGroupState
                    )
                    
                    PositionAssignmentView(
                        role: .sideBase,
                        selectedAthleteId: $stuntGroupState.selectedSideBaseId,
                        team: team,
                        stuntGroupState: stuntGroupState
                    )
                    
                    PositionAssignmentView(
                        role: .frontSpot,
                        selectedAthleteId: $stuntGroupState.selectedFrontSpotId,
                        team: team,
                        stuntGroupState: stuntGroupState
                    )
                }
                
                Spacer()
                
                // Save Button
                Button("Create Stunt Group") {
                    Task {
                        await createStuntGroup()
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(!canSave)
            }
            .padding()
            .navigationTitle("New Stunt Group")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
            .alert("Error", isPresented: $showingErrorAlert) {
                Button("OK") { }
            } message: {
                Text(errorMessage ?? "Unknown error")
            }
        }
    }
    
    private var canSave: Bool {
        !stuntGroupState.groupName.isEmpty && stuntGroupState.hasAnyAssignments && !isLoading
    }
    
    private func createStuntGroup() async {
        isLoading = true
        errorMessage = nil
        
        do {
            try await stuntGroupViewModel.createStuntGroup(
                flyer: getAthlete(for: stuntGroupState.selectedFlyerId),
                spotter: getAthlete(for: stuntGroupState.selectedSpotterId),
                mainBase: getAthlete(for: stuntGroupState.selectedMainBaseId),
                sideBase: getAthlete(for: stuntGroupState.selectedSideBaseId),
                frontSpot: getAthlete(for: stuntGroupState.selectedFrontSpotId),
                groupName: stuntGroupState.groupName
            )
            
            onSave()
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
            showingErrorAlert = true
        }
        
        isLoading = false
    }
    
    private func getAthlete(for athleteId: NSManagedObjectID?) -> Athlete? {
        guard let athleteId = athleteId else { return nil }
        return stuntGroupViewModel.athletes.first { $0.objectID == athleteId }
    }
}
```

## Validation System

### StuntGroupValidationUtils.swift

```swift
/// Utility functions for stunt group validation
struct StuntGroupValidationUtils {
    
    /// Check for duplicate athlete assignments in a stunt group
    static func hasDuplicateAssignments(
        flyer: Athlete?,
        spotter: Athlete?,
        mainBase: Athlete?,
        sideBase: Athlete?,
        frontSpot: Athlete?
    ) -> Bool {
        let athletes = [flyer, spotter, mainBase, sideBase, frontSpot].compactMap { $0 }
        return Set(athletes).count != athletes.count
    }
    
    /// Validate stunt group form
    static func isFormValid(
        groupName: String,
        flyer: Athlete?,
        spotter: Athlete?,
        mainBase: Athlete?,
        sideBase: Athlete?,
        frontSpot: Athlete?
    ) -> Bool {
        // Check if group name is not empty
        guard !groupName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return false
        }
        
        // Check for duplicate assignments
        guard !hasDuplicateAssignments(flyer: flyer, spotter: spotter, mainBase: mainBase, sideBase: sideBase, frontSpot: frontSpot) else {
            return false
        }
        
        // Check if at least one position is assigned
        guard flyer != nil || spotter != nil || mainBase != nil || sideBase != nil || frontSpot != nil else {
            return false
        }
        
        return true
    }
    
    /// Generate duplicate assignments message
    static func duplicateAssignmentsMessage(
        flyer: Athlete?,
        spotter: Athlete?,
        mainBase: Athlete?,
        sideBase: Athlete?,
        frontSpot: Athlete?,
        athleteLookup: (NSManagedObjectID) -> String
    ) -> String {
        let athletes = [flyer, spotter, mainBase, sideBase, frontSpot].compactMap { $0 }
        let athleteCounts = Dictionary(grouping: athletes, by: { $0.objectID })
            .filter { $0.value.count > 1 }
        
        if athleteCounts.isEmpty {
            return ""
        }
        
        let duplicateNames = athleteCounts.compactMap { (id, _) in
            athleteLookup(id)
        }
        
        return "Duplicate assignments: \(duplicateNames.joined(separator: ", "))"
    }
}
```

## Performance Optimizations

### Caching Strategy
- 30-second cache validity for stunt group data
- Background loading to avoid UI blocking
- Intelligent cache invalidation
- Memory-efficient data storage

### UI Responsiveness
- Smooth animations and transitions
- Real-time updates with new data
- Optimized view rendering
- Background processing for expensive operations

## Integration Points

### Team Management
- Team context for stunt group operations
- Team size affects stunt group validation
- Team performance analytics

### Athlete Management
- Athlete assignments affect stunt group creation
- Individual athlete performance tracking
- Position-based athlete assignments

### Routine Management
- Stunt group assignments affect routine scoring
- Skill assignments to stunt groups
- Routine performance tracking

### Practice Sessions
- Stunt group performance tracking
- Practice session analytics
- Performance data feeds back into stunt group analysis

## Error Handling

### Data Validation
- Null safety for Core Data entities
- Graceful handling of missing data
- Fallback values for incomplete stunt groups

### Error Recovery
- Clear error messages with context
- Retry mechanisms for failed operations
- User-friendly error display

## Testing Strategy

### Unit Testing
- Stunt group creation and editing testing
- Validation logic testing
- Mock data validation
- Edge case handling

### Integration Testing
- End-to-end stunt group workflow
- Core Data integration testing
- UI interaction testing
- Performance testing with large datasets

## Future Enhancements

### Planned Features
- **Stunt Group Templates**: Save and reuse stunt group configurations
- **Advanced Analytics**: Stunt group performance analysis
- **Export Functionality**: Stunt group data export
- **Comparative Analysis**: Cross-stunt group performance comparisons

### Technical Improvements
- **Real-time Collaboration**: Multiple coaches managing stunt groups
- **Advanced Caching**: More sophisticated caching strategies
- **Performance Optimization**: Further performance improvements
- **Accessibility**: Enhanced accessibility support

## Related Topics
- [[App Interaction Diagram]] - Overall system architecture
- [[Team Management]] - Team context and management
- [[Athlete Management]] - Athlete assignment system
- [[Routine Management]] - Routine creation and editing
- [[Practice Sessions]] - Practice tracking system
- [[Analytics System]] - Performance analytics integration
