import CoreData
import SwiftUI
import Foundation

// MARK: - Unified Stunt Position Assignment View

struct UnifiedStuntPositionView: View {
    let skill: NSManagedObject? // Skill?
    let attemptNumber: Int?
    let athletes: [Athlete]
    let initialAssignment: StuntGroupAssignment?
    let onSave: (StuntGroupAssignment) -> Void
    let onCancel: () -> Void
    
    @State private var selectedFlyerId: NSManagedObjectID?
    @State private var selectedSpotterId: NSManagedObjectID?
    @State private var selectedMainBaseId: NSManagedObjectID?
    @State private var selectedSideBaseId: NSManagedObjectID?
    @State private var selectedFrontSpotId: NSManagedObjectID?
    @State private var groupName: String = ""
    @State private var isAssigning = false
    @State private var errorMessage: String?
    
    init(
        skill: NSManagedObject? = nil,
        attemptNumber: Int? = nil,
        athletes: [Athlete],
        initialAssignment: StuntGroupAssignment? = nil,
        onSave: @escaping (StuntGroupAssignment) -> Void,
        onCancel: @escaping () -> Void
    ) {
        self.skill = skill
        self.attemptNumber = attemptNumber
        self.athletes = athletes
        self.initialAssignment = initialAssignment
        self.onSave = onSave
        self.onCancel = onCancel
        
        self._selectedFlyerId = State(initialValue: initialAssignment?.flyer?.objectID)
        self._selectedSpotterId = State(initialValue: initialAssignment?.spotter?.objectID)
        self._selectedMainBaseId = State(initialValue: initialAssignment?.mainBase?.objectID)
        self._selectedSideBaseId = State(initialValue: initialAssignment?.sideBase?.objectID)
        self._selectedFrontSpotId = State(initialValue: initialAssignment?.frontSpot?.objectID)
        let defaultName = initialAssignment?.groupName ??
            (skill?.value(forKey: "name") as? String ?? "")
        self._groupName = State(initialValue: defaultName)
    }
    
    var body: some View {
        VStack(spacing: 20) {
            // Header
            if let skill = skill {
                skillHeaderView(skill)
            }
            
            // Position Assignment Section
            ScrollView {
                VStack(spacing: 16) {
                    Text("Assign Athletes to Stunt Positions")
                        .font(.headline)
                        .padding(.top)
                    
                    // Group Name Input
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Group Name (Optional)")
                            .font(.subheadline)
                            .fontWeight(.medium)
                        
                        TextField("Enter group name", text: $groupName)
                            .textFieldStyle(RoundedBorderTextFieldStyle())
                    }
                    
                    // Position Selection
                    VStack(spacing: 12) {
                        positionPicker(
                            title: "Flyer",
                            selectedId: $selectedFlyerId,
                            color: .blue
                        )
                        
                        positionPicker(
                            title: "Spotter", 
                            selectedId: $selectedSpotterId,
                            color: .green
                        )
                        
                        positionPicker(
                            title: "Main Base",
                            selectedId: $selectedMainBaseId,
                            color: .orange
                        )
                        
                        positionPicker(
                            title: "Side Base",
                            selectedId: $selectedSideBaseId,
                            color: .purple
                        )
                        
                        positionPicker(
                            title: "Front Spot",
                            selectedId: $selectedFrontSpotId,
                            color: .red
                        )
                    }
                    
                    // Assignment Summary
                    if hasAnyAssignments {
                        assignmentSummaryView
                    }
                    
                    if let errorMessage {
                        Text(errorMessage)
                            .font(.footnote)
                            .foregroundColor(.red)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .padding()
            }
            
            // Action Buttons
            HStack(spacing: 16) {
                Button("Clear All") {
                    clearAllSelections()
                }
                .buttonStyle(.bordered)
                .disabled(!hasAnyAssignments)
                
                Button("Assign Positions") {
                    assignPositions()
                }
                .buttonStyle(.borderedProminent)
                .disabled(!canAssign || isAssigning)
            }
            .padding()
        }
        .navigationTitle("Stunt Positions")
#if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
#endif
        .toolbar {
#if os(iOS)
            ToolbarItem(placement: .navigationBarLeading) {
                Button("Cancel", action: onCancel)
            }
#else
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel", action: onCancel)
            }
#endif
        }
        .onAppear {
            loadExistingAssignments()
        }
    }
    
    // MARK: - Computed Properties
    
    private var hasAnyAssignments: Bool {
        selectedFlyerId != nil ||
        selectedSpotterId != nil ||
        selectedMainBaseId != nil ||
        selectedSideBaseId != nil ||
        selectedFrontSpotId != nil
    }
    
    private var canAssign: Bool {
        let assignment = stringAssignment
        return ValidationUtils.validateStuntGroupForm(
            selectedFlyerId: assignment.selectedFlyerId,
            selectedSpotterId: assignment.selectedSpotterId,
            selectedMainBaseId: assignment.selectedMainBaseId,
            selectedSideBaseId: assignment.selectedSideBaseId,
            selectedFrontSpotId: assignment.selectedFrontSpotId
        )
    }
    
    private var stringAssignment: StuntGroupStringAssignment {
        StuntGroupStringAssignment(
            selectedFlyerId: selectedFlyerId?.uriRepresentation().absoluteString,
            selectedSpotterId: selectedSpotterId?.uriRepresentation().absoluteString,
            selectedMainBaseId: selectedMainBaseId?.uriRepresentation().absoluteString,
            selectedSideBaseId: selectedSideBaseId?.uriRepresentation().absoluteString,
            selectedFrontSpotId: selectedFrontSpotId?.uriRepresentation().absoluteString
        )
    }
    
    private var normalizedGroupName: String? {
        let trimmed = groupName.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
    
    // MARK: - Helper Views
    
    private func skillHeaderView(_ skill: NSManagedObject) -> some View {
        VStack(spacing: 8) {
            HStack {
                let skillName = skill.value(forKey: "name") as? String ?? "Unnamed Skill"
                if let attemptNumber = attemptNumber {
                    Text("\(skillName) - Attempt \(attemptNumber)")
                        .font(.title2)
                        .fontWeight(.bold)
                } else {
                    Text(skillName)
                        .font(.title2)
                        .fontWeight(.bold)
                }
                
                let isSequence = skill.value(forKey: "isSequence") as? Bool ?? false
                if isSequence {
                    Image(systemName: "arrow.triangle.2.circlepath")
                        .foregroundColor(.blue)
                }
            }
            
            let difficulty = skill.value(forKey: "difficulty") as? String ?? "Unknown"
            Text(difficulty)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .padding(.horizontal, 12)
                .padding(.vertical, 4)
                .background(Color.gray.opacity(0.2))
                .cornerRadius(8)
        }
        .padding()
        .background(Color.gray.opacity(0.1))
        .cornerRadius(12)
        .padding(.horizontal)
    }
    
    private var assignmentSummaryView: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Assignment Summary")
                .font(.headline)
                .foregroundColor(.primary)
            
            VStack(alignment: .leading, spacing: 4) {
                if let athlete = athlete(for: selectedFlyerId) {
                    positionSummaryRow(position: "Flyer", athlete: athlete, color: .blue)
                }
                if let athlete = athlete(for: selectedSpotterId) {
                    positionSummaryRow(position: "Spotter", athlete: athlete, color: .green)
                }
                if let athlete = athlete(for: selectedMainBaseId) {
                    positionSummaryRow(position: "Main Base", athlete: athlete, color: .orange)
                }
                if let athlete = athlete(for: selectedSideBaseId) {
                    positionSummaryRow(position: "Side Base", athlete: athlete, color: .purple)
                }
                if let athlete = athlete(for: selectedFrontSpotId) {
                    positionSummaryRow(position: "Front Spot", athlete: athlete, color: .red)
                }
            }
        }
        .padding()
        .background(Color.blue.opacity(0.1))
        .cornerRadius(12)
    }
    
    private func positionSummaryRow(position: String, athlete: Athlete, color: Color) -> some View {
        HStack {
            Circle()
                .fill(color)
                .frame(width: 8, height: 8)
            Text("\(position): \(athlete.name ?? "Unknown Athlete")")
                .font(.body)
            Spacer()
        }
    }
    
    private func positionPicker(title: String, selectedId: Binding<NSManagedObjectID?>, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Circle()
                    .fill(color)
                    .frame(width: 12, height: 12)
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.medium)
                Spacer()
            }
            
            Menu {
                Button("None") {
                    selectedId.wrappedValue = nil
                }
                
                ForEach(athletes, id: \.objectID) { athlete in
                    let athleteName = athlete.name ?? "Unknown Athlete"
                    Button(athleteName) {
                        selectedId.wrappedValue = athlete.objectID
                    }
                    .disabled(isAthleteSelectedInOtherPosition(athlete.objectID, excluding: title))
                }
            } label: {
                HStack {
                    if let selectedId = selectedId.wrappedValue,
                       let selectedAthlete = athlete(for: selectedId) {
                        Text(selectedAthlete.name ?? "Unknown Athlete")
                            .foregroundColor(.primary)
                    } else {
                        Text("Select \(title)")
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                    Image(systemName: "chevron.down")
                        .foregroundColor(.secondary)
                        .font(.caption)
                }
                .padding()
                .background(Color.gray.opacity(0.1))
                .cornerRadius(8)
            }
        }
    }
    
    // MARK: - Helper Functions
    
    private func athlete(for id: NSManagedObjectID?) -> Athlete? {
        guard let id = id else { return nil }
        return athletes.first { $0.objectID == id }
    }
    
    private func isAthleteSelectedInOtherPosition(_ athleteId: NSManagedObjectID?, excluding title: String) -> Bool {
        guard let athleteId = athleteId else { return false }
        
        let otherIds = [selectedFlyerId, selectedSpotterId, selectedMainBaseId, selectedSideBaseId, selectedFrontSpotId]
            .compactMap { $0 }
            .filter { $0 != athleteId }
        
        return otherIds.contains(athleteId)
    }
    
    private func clearAllSelections() {
        selectedFlyerId = nil
        selectedSpotterId = nil
        selectedMainBaseId = nil
        selectedSideBaseId = nil
        selectedFrontSpotId = nil
        groupName = initialAssignment?.groupName ??
            (skill?.value(forKey: "name") as? String ?? "")
        errorMessage = nil
    }
    
    private func loadExistingAssignments() {
        // Existing assignments can be injected via initialAssignment during initialization
    }
    
    private func assignPositions() {
        guard let assignment = buildAssignment() else { return }
        
        isAssigning = true
        onSave(assignment)
        isAssigning = false
    }
    
    private func buildAssignment() -> StuntGroupAssignment? {
        guard let flyer = athlete(for: selectedFlyerId) else {
            errorMessage = NSLocalizedString("Select a flyer before assigning.", comment: "Missing flyer validation")
            return nil
        }
        
        if ValidationUtils.hasDuplicateAssignments(stringAssignment) {
            errorMessage = NSLocalizedString("Each athlete can only hold one position.", comment: "Duplicate assignment validation")
            return nil
        }
        
        let assignment = StuntGroupAssignment(
            flyer: flyer,
            spotter: athlete(for: selectedSpotterId),
            mainBase: athlete(for: selectedMainBaseId),
            sideBase: athlete(for: selectedSideBaseId),
            frontSpot: athlete(for: selectedFrontSpotId),
            groupName: normalizedGroupName
        )
        
        if !assignment.hasAnyAssignments {
            errorMessage = NSLocalizedString("Assign at least one position before saving.", comment: "Empty assignment validation")
            return nil
        }
        
        errorMessage = nil
        return assignment
    }
    
}

// MARK: - Supporting Types
// StuntGroupAssignment is now defined in Shared/StuntGroupAssignment.swift

// MARK: - Preview

#Preview {
    NavigationView {
        UnifiedStuntPositionView(
            athletes: [],
            initialAssignment: nil,
            onSave: { _ in },
            onCancel: { }
        )
    }
}
