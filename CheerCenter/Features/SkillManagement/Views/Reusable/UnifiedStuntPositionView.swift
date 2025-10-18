import CoreData
import SwiftUI
import Foundation

// MARK: - Unified Stunt Position Assignment View

struct UnifiedStuntPositionView: View {
    let skill: NSManagedObject? // Skill?
    let attemptNumber: Int?
    let athletes: [NSManagedObject] // [Athlete]
    let onSave: (Any) -> Void // StuntGroupAssignment
    let onCancel: () -> Void
    
    @State private var selectedFlyerId: NSManagedObjectID?
    @State private var selectedSpotterId: NSManagedObjectID?
    @State private var selectedMainBaseId: NSManagedObjectID?
    @State private var selectedSideBaseId: NSManagedObjectID?
    @State private var selectedFrontSpotId: NSManagedObjectID?
    @State private var groupName: String = "Select a Flyer"
    @State private var isAssigning = false
    
    init(
        skill: NSManagedObject? = nil,
        attemptNumber: Int? = nil,
        athletes: [NSManagedObject],
        onSave: @escaping (Any) -> Void,
        onCancel: @escaping () -> Void
    ) {
        self.skill = skill
        self.attemptNumber = attemptNumber
        self.athletes = athletes
        self.onSave = onSave
        self.onCancel = onCancel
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
                .disabled(!hasAnyAssignments)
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
    
    private func positionSummaryRow(position: String, athlete: NSManagedObject, color: Color) -> some View {
        HStack {
            Circle()
                .fill(color)
                .frame(width: 8, height: 8)
            let athleteName = athlete.value(forKey: "name") as? String ?? "Unknown Athlete"
            Text("\(position): \(athleteName)")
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
                    let athleteName = athlete.value(forKey: "name") as? String ?? "Unknown Athlete"
                    Button(athleteName) {
                        selectedId.wrappedValue = athlete.objectID
                    }
                    .disabled(isAthleteSelectedInOtherPosition(athlete.objectID, excluding: title))
                }
            } label: {
                HStack {
                    if let selectedId = selectedId.wrappedValue,
                       let selectedAthlete = athlete(for: selectedId) {
                        let athleteName = selectedAthlete.value(forKey: "name") as? String ?? "Unknown Athlete"
                        Text(athleteName)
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
    
    private func athlete(for id: NSManagedObjectID?) -> NSManagedObject? {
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
        groupName = "Select a Flyer"
    }
    
    private func loadExistingAssignments() {
        // Load existing assignments based on skill and attempt number
        // This would be implemented based on the specific use case
    }
    
    private func assignPositions() {
        guard hasAnyAssignments else { return }
        
        isAssigning = true
        
        let sanitizedGroupName = groupName.trimmingCharacters(in: .whitespacesAndNewlines)
        let resolvedGroupName = sanitizedGroupName.isEmpty || sanitizedGroupName == "Select a Flyer"
            ? nil
            : sanitizedGroupName
        
        // Create a simple assignment object
        let assignment = [
            "flyer": selectedFlyerId,
            "spotter": selectedSpotterId,
            "mainBase": selectedMainBaseId,
            "sideBase": selectedSideBaseId,
            "frontSpot": selectedFrontSpotId,
            "groupName": resolvedGroupName
        ] as [String: Any?]
        
        onSave(assignment)
        isAssigning = false
    }
    
}

// MARK: - Supporting Types
// StuntGroupAssignment is now defined in Shared/StuntGroupAssignment.swift

// MARK: - Preview

#Preview {
    NavigationView {
        UnifiedStuntPositionView(
            athletes: [],
            onSave: { _ in },
            onCancel: { }
        )
    }
}
