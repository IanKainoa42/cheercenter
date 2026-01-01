import CoreData
import Foundation
import SwiftUI

// MARK: - Unified Stunt Position Assignment View

struct UnifiedStuntPositionView: View {
    let skill: Skill?
    let attemptNumber: Int?
    let athletes: [Athlete]
    let initialAssignment: StuntGroupAssignment?
    let onSave: (StuntGroupAssignment) -> Void
    let onCancel: () -> Void

    @State private var selectedFlyer: Athlete?
    @State private var selectedSpotter: Athlete?
    @State private var selectedMainBase: Athlete?
    @State private var selectedSideBase: Athlete?
    @State private var selectedFrontSpot: Athlete?
    @State private var groupName: String = ""
    @State private var isAssigning = false
    @State private var errorMessage: String?

    @Environment(\.managedObjectContext) private var viewContext

    init(
        skill: Skill? = nil,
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

        self._selectedFlyer = State(initialValue: initialAssignment?.flyer)
        self._selectedSpotter = State(initialValue: initialAssignment?.spotter)
        self._selectedMainBase = State(initialValue: initialAssignment?.mainBase)
        self._selectedSideBase = State(initialValue: initialAssignment?.sideBase)
        self._selectedFrontSpot = State(initialValue: initialAssignment?.frontSpot)
        let defaultName =
            initialAssignment?.groupName ?? (skill?.name ?? "")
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
                            selectedAthlete: $selectedFlyer,
                            color: .blue
                        )

                        positionPicker(
                            title: "Spotter",
                            selectedAthlete: $selectedSpotter,
                            color: .green
                        )

                        positionPicker(
                            title: "Main Base",
                            selectedAthlete: $selectedMainBase,
                            color: .orange
                        )

                        positionPicker(
                            title: "Side Base",
                            selectedAthlete: $selectedSideBase,
                            color: .purple
                        )

                        positionPicker(
                            title: "Front Spot",
                            selectedAthlete: $selectedFrontSpot,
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
                .hidden()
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
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        assignPositions()
                    }
                    .fontWeight(.bold)
                    .disabled(!canAssign || isAssigning)
                }
            #endif
        }
        .interactiveDismissDisabled()
        .onAppear {
            loadExistingAssignments()
        }
        .onChange(of: selectedFlyer) { _, newFlyer in
            updateGroupName(for: newFlyer)
        }
    }

    // MARK: - Computed Properties

    private var hasAnyAssignments: Bool {
        selectedFlyer != nil || selectedSpotter != nil || selectedMainBase != nil
            || selectedSideBase != nil || selectedFrontSpot != nil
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
            selectedFlyerId: selectedFlyer?.id?.uuidString,
            selectedSpotterId: selectedSpotter?.id?.uuidString,
            selectedMainBaseId: selectedMainBase?.id?.uuidString,
            selectedSideBaseId: selectedSideBase?.id?.uuidString,
            selectedFrontSpotId: selectedFrontSpot?.id?.uuidString
        )
    }

    private var normalizedGroupName: String? {
        let trimmed = groupName.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    // MARK: - Helper Views

    private func skillHeaderView(_ skill: Skill) -> some View {
        VStack(spacing: 8) {
            HStack {
                let skillName = skill.name ?? "Unnamed Skill"
                if let attemptNumber = attemptNumber {
                    Text("\(skillName) - Attempt \(attemptNumber)")
                        .font(.title2)
                        .fontWeight(.bold)
                } else {
                    Text(skillName)
                        .font(.title2)
                        .fontWeight(.bold)
                }

                let isSequence = skill.isSequence
                if isSequence {
                    Image(systemName: "arrow.triangle.2.circlepath")
                        .foregroundColor(.blue)
                }
            }

            let difficulty = skill.difficulty ?? "Unknown"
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
                if let athlete = selectedFlyer {
                    positionSummaryRow(position: "Flyer", athlete: athlete, color: .blue)
                }
                if let athlete = selectedSpotter {
                    positionSummaryRow(position: "Spotter", athlete: athlete, color: .green)
                }
                if let athlete = selectedMainBase {
                    positionSummaryRow(position: "Main Base", athlete: athlete, color: .orange)
                }
                if let athlete = selectedSideBase {
                    positionSummaryRow(position: "Side Base", athlete: athlete, color: .purple)
                }
                if let athlete = selectedFrontSpot {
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

    private func positionPicker(title: String, selectedAthlete: Binding<Athlete?>, color: Color)
        -> some View
    {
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
                    selectedAthlete.wrappedValue = nil
                }

                ForEach(athletes, id: \.id) { athlete in
                    let athleteName = athlete.name ?? "Unknown Athlete"
                    Button(athleteName) {
                        selectedAthlete.wrappedValue = athlete
                    }
                    .disabled(isAthleteSelectedInOtherPosition(athlete.id, excluding: title))
                }
            } label: {
                HStack {
                    if let athlete = selectedAthlete.wrappedValue {
                        Text(athlete.name ?? "Unknown Athlete")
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

    private func athlete(for id: UUID?) -> Athlete? {
        guard let id = id else { return nil }
        return athletes.first { $0.id == id }
    }

    private func isAthleteSelectedInOtherPosition(
        _ athleteId: UUID?, excluding title: String
    ) -> Bool {
        guard let athleteId = athleteId else { return false }

        let otherIds = [
            selectedFlyer?.id, selectedSpotter?.id, selectedMainBase?.id,
            selectedSideBase?.id, selectedFrontSpot?.id,
        ]
        .compactMap { $0 }
        .filter { $0 != athleteId }

        return otherIds.contains(athleteId)
    }

    private func clearAllSelections() {
        selectedFlyer = nil
        selectedSpotter = nil
        selectedMainBase = nil
        selectedSideBase = nil
        selectedFrontSpot = nil
        groupName = initialAssignment?.groupName ?? (skill?.value(forKey: "name") as? String ?? "")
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
        guard let flyer = selectedFlyer else {
            errorMessage = NSLocalizedString(
                "Select a flyer before assigning.", comment: "Missing flyer validation")
            return nil
        }

        if ValidationUtils.hasDuplicateAssignments(stringAssignment) {
            errorMessage = NSLocalizedString(
                "Each athlete can only hold one position.",
                comment: "Duplicate assignment validation")
            return nil
        }

        let assignment = StuntGroupAssignment(
            flyer: flyer,
            spotter: selectedSpotter,
            mainBase: selectedMainBase,
            sideBase: selectedSideBase,
            frontSpot: selectedFrontSpot,
            groupName: normalizedGroupName
        )

        if !assignment.hasAnyAssignments {
            errorMessage = NSLocalizedString(
                "Assign at least one position before saving.",
                comment: "Empty assignment validation")
            return nil
        }

        errorMessage = nil
        return assignment
    }
    private func updateGroupName(for flyer: Athlete?) {
        guard let team = skill?.routine?.team ?? skill?.section?.routine?.team else { return }

        let newName = StuntGroupNamingUtils.generateNameFromFlyer(
            flyer, team: team, context: viewContext)

        // Update if empty, or if it matches the skill name (default), or looks like a generated name
        if groupName.isEmpty || groupName == skill?.name || groupName.contains("Group") {
            groupName = newName
        }
    }
}

// MARK: - Supporting Types
// StuntGroupAssignment is now defined in Shared/StuntGroupAssignment.swift

// MARK: - Preview

#Preview {
    NavigationStack {
        UnifiedStuntPositionView(
            athletes: [],
            initialAssignment: nil,
            onSave: { _ in },
            onCancel: {}
        )
    }
}
