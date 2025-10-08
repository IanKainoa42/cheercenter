import SwiftUI
import CoreData

// MARK: - Unified Stunt Position Assignment View

struct UnifiedStuntPositionView: View {
    let skill: Skill?
    let attemptNumber: Int?
    let athletes: [Athlete]
    let onSave: (StuntGroupAssignment) -> Void
    let onCancel: () -> Void
    
    @StateObject private var stuntGroupState = StuntGroupState()
    @State private var isAssigning = false
    
    init(
        skill: Skill? = nil,
        attemptNumber: Int? = nil,
        athletes: [Athlete],
        onSave: @escaping (StuntGroupAssignment) -> Void,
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
                    
                    // Use reusable position pickers
                    StuntPositionPickersView(
                        athletes: athletes,
                        selectedFlyerId: $stuntGroupState.selectedFlyerId,
                        selectedSpotterId: $stuntGroupState.selectedSpotterId,
                        selectedMainBaseId: $stuntGroupState.selectedMainBaseId,
                        selectedSideBaseId: $stuntGroupState.selectedSideBaseId,
                        selectedFrontSpotId: $stuntGroupState.selectedFrontSpotId,
                        groupName: $stuntGroupState.groupName,
                        safeAthlete: { stuntGroupState.athlete(for: $0, from: athletes) },
                        isAthleteSelectedInOtherPosition: stuntGroupState.isAthleteSelectedInOtherPosition(_:excluding:)
                    )
                    
                    // Assignment Summary
                    if stuntGroupState.hasAnyAssignments {
                        assignmentSummaryView
                    }
                }
                .padding()
            }
            
            // Action Buttons
            HStack(spacing: 16) {
                ActionButtonView(
                    title: "Clear All",
                    action: { stuntGroupState.clearAllSelections() },
                    style: .secondary,
                    isDisabled: !stuntGroupState.hasAnyAssignments
                )
                
                ActionButtonView(
                    title: "Assign Positions",
                    action: assignPositions,
                    isLoading: isAssigning,
                    isDisabled: !stuntGroupState.hasAnyAssignments
                )
            }
            .padding()
        }
        .navigationTitle("Stunt Positions")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button("Cancel", action: onCancel)
            }
        }
        .onAppear {
            loadExistingAssignments()
        }
    }
    
    private func skillHeaderView(_ skill: Skill) -> some View {
        VStack(spacing: 8) {
            HStack {
                if let attemptNumber = attemptNumber {
                    Text("\(skill.name ?? "Unnamed Skill") - Attempt \(attemptNumber)")
                        .font(.title2)
                        .fontWeight(.bold)
                } else {
                    Text(skill.name ?? "Unnamed Skill")
                        .font(.title2)
                        .fontWeight(.bold)
                }
                
                if skill.isSequence {
                    Image(systemName: "arrow.triangle.2.circlepath")
                        .foregroundColor(.blue)
                }
            }
            
            Text(skill.difficulty ?? "Unknown")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .padding(.horizontal, 12)
                .padding(.vertical, 4)
                .background(Color(UIColor.systemGray5))
                .cornerRadius(8)
        }
        .padding()
        .background(Color(UIColor.systemGray6))
        .cornerRadius(12)
        .padding(.horizontal)
    }
    
    private var assignmentSummaryView: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Assignment Summary")
                .font(.headline)
                .foregroundColor(.primary)
            
            VStack(alignment: .leading, spacing: 4) {
                if let athlete = stuntGroupState.athlete(for: stuntGroupState.selectedFlyerId, from: athletes) {
                    positionSummaryRow(position: "Flyer", athlete: athlete, color: .blue)
                }
                if let athlete = stuntGroupState.athlete(for: stuntGroupState.selectedSpotterId, from: athletes) {
                    positionSummaryRow(position: "Spotter", athlete: athlete, color: .green)
                }
                if let athlete = stuntGroupState.athlete(for: stuntGroupState.selectedMainBaseId, from: athletes) {
                    positionSummaryRow(position: "Main Base", athlete: athlete, color: .orange)
                }
                if let athlete = stuntGroupState.athlete(for: stuntGroupState.selectedSideBaseId, from: athletes) {
                    positionSummaryRow(position: "Side Base", athlete: athlete, color: .purple)
                }
                if let athlete = stuntGroupState.athlete(for: stuntGroupState.selectedFrontSpotId, from: athletes) {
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
            Text("\(position): \(AthleteNameFormatter.shortName(for: athlete))")
                .font(.body)
            Spacer()
        }
    }
    
    private func loadExistingAssignments() {
        // Load existing assignments based on skill and attempt number
        // This would be implemented based on the specific use case
    }
    
    private func assignPositions() {
        guard stuntGroupState.hasAnyAssignments else { return }
        
        isAssigning = true
        
        let sanitizedGroupName = stuntGroupState.groupName.trimmingCharacters(in: .whitespacesAndNewlines)
        let resolvedGroupName = sanitizedGroupName.isEmpty || sanitizedGroupName == StuntGroupState.defaultGroupName
            ? nil
            : sanitizedGroupName
        
        let assignment = StuntGroupAssignment(
            flyer: stuntGroupState.athlete(for: stuntGroupState.selectedFlyerId, from: athletes),
            spotter: stuntGroupState.athlete(for: stuntGroupState.selectedSpotterId, from: athletes),
            mainBase: stuntGroupState.athlete(for: stuntGroupState.selectedMainBaseId, from: athletes),
            sideBase: stuntGroupState.athlete(for: stuntGroupState.selectedSideBaseId, from: athletes),
            frontSpot: stuntGroupState.athlete(for: stuntGroupState.selectedFrontSpotId, from: athletes),
            groupName: resolvedGroupName
        )
        
        onSave(assignment)
        isAssigning = false
    }
}

// MARK: - Supporting Types
// StuntGroupAssignment is now defined in Shared/StuntGroupAssignment.swift

// MARK: - Preview

#Preview {
    let context = PersistenceController.shared.container.viewContext
    let athletes = (0..<5).map { i in
        let athlete = Athlete(context: context)
        athlete.name = "Athlete \(i + 1)"
        return athlete
    }
    
    return NavigationView {
        UnifiedStuntPositionView(
            athletes: athletes,
            onSave: { _ in },
            onCancel: { }
        )
    }
}
