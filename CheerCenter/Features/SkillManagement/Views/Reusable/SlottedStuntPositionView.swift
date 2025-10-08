import SwiftUI
import CoreData
import Foundation

// MARK: - Slotted Stunt Position Assignment View

struct SlottedStuntPositionView: View {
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
        NavigationStack {
            VStack(spacing: 0) {
                // Header
                if let skill = skill {
                    skillHeaderView(skill)
                }
                
                // Position Assignment Section
                ScrollView {
                    VStack(spacing: 20) {
                        Text("Assign Athletes to Stunt Positions")
                            .font(.title2)
                            .fontWeight(.semibold)
                            .padding(.top)
                        
                        // Group Name Input
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Stunt Group Name")
                                .font(.headline)
                                .foregroundColor(.secondary)
                            
                            TextField("Enter group name", text: $stuntGroupState.groupName)
                                .textFieldStyle(RoundedBorderTextFieldStyle())
                                .onChange(of: stuntGroupState.selectedFlyerId) { newId in
                                    stuntGroupState.updateGroupName(from: safeAthlete(newId))
                                }
                        }
                        .padding(.horizontal)
                        
                        // Slotted Position Columns
                        Grid(alignment: .top, horizontalSpacing: 8, verticalSpacing: 16) {
                            GridRow {
                                // Flyer (top, spans two columns for visual centering)
                                StuntPositionSlotView(
                                    role: .flyer,
                                    athletes: athletes,
                                    selectedId: $stuntGroupState.selectedFlyerId,
                                    safeAthlete: safeAthlete,
                                    isAthleteSelectedInOtherPosition: stuntGroupState.isAthleteSelectedInOtherPosition(_:excluding:),
                                    onSelectionChange: { newId in
                                        stuntGroupState.updateGroupName(from: safeAthlete(newId))
                                    }
                                )
                                .gridCellColumns(2)
                                
                                // Spotter (top right)
                                StuntPositionSlotView(
                                    role: .spotter,
                                    athletes: athletes,
                                    selectedId: $stuntGroupState.selectedSpotterId,
                                    safeAthlete: safeAthlete,
                                    isAthleteSelectedInOtherPosition: stuntGroupState.isAthleteSelectedInOtherPosition(_:excluding:),
                                    onSelectionChange: { _ in }
                                )
                            }
                            
                            GridRow {
                                // Main Base (bottom left)
                                StuntPositionSlotView(
                                    role: .mainBase,
                                    athletes: athletes,
                                    selectedId: $stuntGroupState.selectedMainBaseId,
                                    safeAthlete: safeAthlete,
                                    isAthleteSelectedInOtherPosition: stuntGroupState.isAthleteSelectedInOtherPosition(_:excluding:),
                                    onSelectionChange: { _ in }
                                )
                                
                                // Side Base (bottom center)
                                StuntPositionSlotView(
                                    role: .sideBase,
                                    athletes: athletes,
                                    selectedId: $stuntGroupState.selectedSideBaseId,
                                    safeAthlete: safeAthlete,
                                    isAthleteSelectedInOtherPosition: stuntGroupState.isAthleteSelectedInOtherPosition(_:excluding:),
                                    onSelectionChange: { _ in }
                                )
                                
                                // Front Spot (bottom right)
                                StuntPositionSlotView(
                                    role: .frontSpot,
                                    athletes: athletes,
                                    selectedId: $stuntGroupState.selectedFrontSpotId,
                                    safeAthlete: safeAthlete,
                                    isAthleteSelectedInOtherPosition: stuntGroupState.isAthleteSelectedInOtherPosition(_:excluding:),
                                    onSelectionChange: { _ in }
                                )
                            }
                        }
                        .padding(.horizontal)
                        
                        // Assignment Summary
                        if stuntGroupState.hasAnyAssignments {
                            assignmentSummaryView
                        }
                    }
                    .padding()
                }
                
                // Action Buttons
                HStack(spacing: 16) {
                    Button("Cancel") {
                        onCancel()
                    }
                    .buttonStyle(.bordered)
                    .foregroundColor(.red)
                    
                    Button("Save Assignment") {
                        saveAssignment()
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(!stuntGroupState.hasAnyAssignments || isAssigning)
                }
                .padding()
                .background(Color(.systemBackground))
            }
            .navigationTitle("Stunt Group Assignment")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
    
    // MARK: - Helper Methods
    
    private func safeAthlete(_ id: NSManagedObjectID?) -> Athlete? {
        guard let id = id else { return nil }
        
        // Validate the object ID first
        guard !id.isTemporaryID else { return nil }
        
        return athletes.first { athlete in
            guard CoreDataSafetyUtils.isValidObject(athlete) else { return false }
            
            // Use safe object ID comparison
            guard let athleteId = CoreDataSafetyUtils.safeGetObjectID(athlete) else { return false }
            
            return athleteId == id
        }
    }
    
    private func saveAssignment() {
        isAssigning = true
        
        let sanitizedGroupName = stuntGroupState.groupName.trimmingCharacters(in: .whitespacesAndNewlines)
        let resolvedGroupName = sanitizedGroupName.isEmpty || sanitizedGroupName == StuntGroupState.defaultGroupName
            ? nil
            : sanitizedGroupName
        
        let assignment = StuntGroupAssignment(
            flyer: safeAthlete(stuntGroupState.selectedFlyerId),
            spotter: safeAthlete(stuntGroupState.selectedSpotterId),
            mainBase: safeAthlete(stuntGroupState.selectedMainBaseId),
            sideBase: safeAthlete(stuntGroupState.selectedSideBaseId),
            frontSpot: safeAthlete(stuntGroupState.selectedFrontSpotId),
            groupName: resolvedGroupName
        )
        
        onSave(assignment)
        isAssigning = false
    }
    
    // MARK: - View Components
    
    private func skillHeaderView(_ skill: Skill) -> some View {
        VStack(spacing: 8) {
            if let attemptNumber = attemptNumber {
                Text("\(skill.name ?? "Unknown Skill") • Attempt \(attemptNumber)")
                    .font(.title2)
                    .fontWeight(.semibold)
            } else {
                Text(skill.name ?? "Unknown Skill")
                    .font(.title2)
                    .fontWeight(.semibold)
            }
            
            Text("Difficulty: \(skill.difficulty?.isEmpty == false ? skill.difficulty! : "Unknown")")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
        .padding(.horizontal)
    }
    
    private var assignmentSummaryView: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Assignment Summary")
                .font(.headline)
                .foregroundColor(.secondary)
            
            VStack(alignment: .leading, spacing: 4) {
                if let flyer = stuntGroupState.athlete(for: stuntGroupState.selectedFlyerId, from: athletes) {
                    Text("Flyer: \(AthleteNameFormatter.displayName(for: flyer, among: athletes))")
                }
                if let spotter = stuntGroupState.athlete(for: stuntGroupState.selectedSpotterId, from: athletes) {
                    Text("Spotter: \(AthleteNameFormatter.displayName(for: spotter, among: athletes))")
                }
                if let mainBase = stuntGroupState.athlete(for: stuntGroupState.selectedMainBaseId, from: athletes) {
                    Text("Main Base: \(AthleteNameFormatter.displayName(for: mainBase, among: athletes))")
                }
                if let sideBase = stuntGroupState.athlete(for: stuntGroupState.selectedSideBaseId, from: athletes) {
                    Text("Side Base: \(AthleteNameFormatter.displayName(for: sideBase, among: athletes))")
                }
                if let frontSpot = stuntGroupState.athlete(for: stuntGroupState.selectedFrontSpotId, from: athletes) {
                    Text("Front Spot: \(AthleteNameFormatter.displayName(for: frontSpot, among: athletes))")
                }
            }
            .font(.subheadline)
        }
        .padding()
        .background(Color.blue.opacity(0.1))
        .cornerRadius(12)
        .padding(.horizontal)
    }
}

// MARK: - Position Slot View

struct StuntPositionSlotView: View {
    let role: StuntRole
    let athletes: [Athlete]
    @Binding var selectedId: NSManagedObjectID?
    let safeAthlete: (NSManagedObjectID?) -> Athlete?
    let isAthleteSelectedInOtherPosition: (NSManagedObjectID?, StuntRole) -> Bool
    let onSelectionChange: (NSManagedObjectID?) -> Void
    
    @State private var showingAthletePicker = false
    
    var body: some View {
        VStack(spacing: 8) {
            // Position Title
            Text(role.rawValue)
                .font(.headline)
                .fontWeight(.semibold)
                .foregroundColor(.primary)
            
            // Athlete Slot
            Button(action: {
                showingAthletePicker = true
            }) {
                VStack(spacing: 4) {
                    if let athlete = safeAthlete(selectedId) {
                        // Selected athlete
                        Text(AthleteNameFormatter.displayName(for: athlete, among: athletes))
                            .font(.subheadline)
                            .fontWeight(.medium)
                            .foregroundColor(.primary)
                            .multilineTextAlignment(.center)
                        
                        Text("Tap to change")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    } else {
                        // Empty slot
                        Image(systemName: "person.circle")
                            .font(.title2)
                            .foregroundColor(.secondary)
                        
                        Text("Tap to select")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                .frame(minHeight: 80)
                .frame(maxWidth: .infinity)
                .padding()
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(selectedId != nil ? Color.blue.opacity(0.1) : Color(.systemGray6))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(selectedId != nil ? Color.blue : Color.gray.opacity(0.3), lineWidth: 2)
                        )
                )
            }
            .buttonStyle(PlainButtonStyle())
            
            // Clear button
            if selectedId != nil {
                Button("Clear") {
                    selectedId = nil
                    onSelectionChange(nil)
                }
                .font(.caption)
                .foregroundColor(.red)
            }
        }
        .sheet(isPresented: $showingAthletePicker) {
            AthletePickerView(
                athletes: athletes,
                selectedId: $selectedId,
                role: role,
                isAthleteSelectedInOtherPosition: isAthleteSelectedInOtherPosition,
                onSelectionChange: onSelectionChange
            )
        }
    }
}

// MARK: - Athlete Picker View

struct AthletePickerView: View {
    let athletes: [Athlete]
    @Binding var selectedId: NSManagedObjectID?
    let role: StuntRole
    let isAthleteSelectedInOtherPosition: (NSManagedObjectID?, StuntRole) -> Bool
    let onSelectionChange: (NSManagedObjectID?) -> Void
    
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            List {
                // None option
                Button(action: {
                    selectedId = nil
                    onSelectionChange(nil)
                    dismiss()
                }) {
                    HStack {
                        Image(systemName: "person.circle.slash")
                            .foregroundColor(.secondary)
                        Text("None")
                            .foregroundColor(.primary)
                        Spacer()
                        if selectedId == nil {
                            Image(systemName: "checkmark")
                                .foregroundColor(.blue)
                        }
                    }
                }
                .buttonStyle(PlainButtonStyle())
                
                // Athletes - filter out invalid objects and use safe ID
                ForEach(athletes.filter { CoreDataSafetyUtils.isValidObject($0) }, id: \.id) { athlete in
                    Button(action: {
                        guard let athleteId = CoreDataSafetyUtils.safeGetObjectID(athlete) else { return }
                        selectedId = athleteId
                        onSelectionChange(athleteId)
                        dismiss()
                    }) {
                        HStack {
                            Image(systemName: "person.circle.fill")
                                .foregroundColor(.blue)
                            
                            VStack(alignment: .leading, spacing: 2) {
                                Text(AthleteNameFormatter.displayName(for: athlete, among: athletes))
                                    .font(.subheadline)
                                    .fontWeight(.medium)
                                    .foregroundColor(.primary)
                                
                                if let athleteId = CoreDataSafetyUtils.safeGetObjectID(athlete),
                                   isAthleteSelectedInOtherPosition(athleteId, role) {
                                    Text("Already assigned to another position")
                                        .font(.caption)
                                        .foregroundColor(.orange)
                                }
                            }
                            
                            Spacer()
                            
                            if let athleteId = CoreDataSafetyUtils.safeGetObjectID(athlete),
                               selectedId == athleteId {
                                Image(systemName: "checkmark")
                                    .foregroundColor(.blue)
                            }
                        }
                    }
                    .buttonStyle(PlainButtonStyle())
                    .disabled({
                        guard let athleteId = CoreDataSafetyUtils.safeGetObjectID(athlete) else { return true }
                        return isAthleteSelectedInOtherPosition(athleteId, role)
                    }())
                    .opacity({
                        guard let athleteId = CoreDataSafetyUtils.safeGetObjectID(athlete) else { return 0.6 }
                        return isAthleteSelectedInOtherPosition(athleteId, role) ? 0.6 : 1.0
                    }())
                }
            }
            .navigationTitle("Select \(role.rawValue)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
        }
    }
}

// MARK: - Preview

#Preview {
    let context = PersistenceController.shared.container.viewContext
    let team = Team(context: context)
    team.id = UUID()
    team.name = "Sample Team"
    team.createdDate = Date()
    
    let athlete1 = Athlete(context: context)
    athlete1.id = UUID()
    athlete1.name = "Sarah Johnson"
    athlete1.team = team
    
    let athlete2 = Athlete(context: context)
    athlete2.id = UUID()
    athlete2.name = "Emma Smith"
    athlete2.team = team
    
    let athlete3 = Athlete(context: context)
    athlete3.id = UUID()
    athlete3.name = "Maya Patel"
    athlete3.team = team
    
    let athlete4 = Athlete(context: context)
    athlete4.id = UUID()
    athlete4.name = "Alex Chen"
    athlete4.team = team
    
    let athlete5 = Athlete(context: context)
    athlete5.id = UUID()
    athlete5.name = "Jordan Williams"
    athlete5.team = team
    
    return SlottedStuntPositionView(
        athletes: [athlete1, athlete2, athlete3, athlete4, athlete5],
        onSave: { _ in },
        onCancel: { }
    )
    .environmentObject(AppStateManager.shared.stuntGroupViewModel)
}
