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

    @StateObject private var stuntGroupState = StuntGroupState()
    @State private var isAssigning = false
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
    }

    var body: some View {
        formContent
    }

    @ViewBuilder
    private var formContent: some View {
        List {
            // Header
            SwiftUI.Section {
                if let skill = skill {
                    skillHeaderView(skill)
                        #if os(iOS)
                        .listRowBackground(Color.clear)
                        #endif
                } else {
                    EmptyView()
                }
            }

            // Group Name
            SwiftUI.Section("Group Name") {
                TextField("Enter group name", text: $stuntGroupState.groupName)
                    .textInputAutocapitalization(.words)
            }

            // Positions
            StuntPositionPickersContent(athletes: athletes, stuntGroupState: stuntGroupState)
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
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        assignPositions()
                    }
                    .disabled(!canAssign || isAssigning)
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
            if let assignment = initialAssignment {
                stuntGroupState.configure(with: assignment)
            } else {
                // Ensure default name logic is applied
                stuntGroupState.updateGroupName(from: nil)
                // If we have a skill but no initial name, use skill name as default
                if stuntGroupState.groupName == StuntGroupState.defaultGroupName,
                    let skillName = skill?.name
                {
                    stuntGroupState.groupName = skillName
                }
            }
        }
        .onChange(of: stuntGroupState.selectedFlyer) { _, newFlyer in
            updateGroupName(for: newFlyer)
        }
    }

    // MARK: - Computed Properties

    private var canAssign: Bool {
        stuntGroupState.isFormValid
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
        .frame(maxWidth: .infinity)
        .background(Color.gray.opacity(0.1))
        .cornerRadius(12)
        .padding(.vertical)
    }

    // MARK: - Helper Functions

    private func assignPositions() {
        isAssigning = true

        let assignment = StuntGroupAssignment(
            flyer: stuntGroupState.selectedFlyer,
            spotter: stuntGroupState.selectedSpotter,
            mainBase: stuntGroupState.selectedMainBase,
            sideBase: stuntGroupState.selectedSideBase,
            frontSpot: stuntGroupState.selectedFrontSpot,
            groupName: stuntGroupState.groupName
        )

        onSave(assignment)
        isAssigning = false
    }

    private func updateGroupName(for flyer: Athlete?) {
        guard let team = skill?.routine?.team ?? skill?.section?.routine?.team else { return }

        let newName = StuntGroupNamingUtils.generateNameFromFlyer(
            flyer, team: team, context: viewContext)

        // Update if empty, or if it matches the skill name (default), or looks like a generated name
        let currentName = stuntGroupState.groupName
        if currentName.isEmpty || currentName == skill?.name || currentName.contains("Group")
            || currentName == StuntGroupState.defaultGroupName
            || currentName == StuntGroupState.unknownFlyerName
        {
            stuntGroupState.groupName = newName
        }
    }
}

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

