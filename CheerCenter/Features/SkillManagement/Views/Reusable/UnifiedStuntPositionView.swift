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
            SwiftUI.Section(
                header: Text("Group Name"),
                footer: Text(
                    "Name automatically updates when a flyer is selected, unless you customize it.")
            ) {
                HStack {
                    TextField(
                        "Enter group name",
                        text: Binding(
                            get: { stuntGroupState.groupName },
                            set: { newValue in
                                stuntGroupState.shouldAutoUpdateName = false
                                stuntGroupState.groupName = newValue
                            }
                        )
                    )
                    .textInputAutocapitalization(.words)

                    if !stuntGroupState.groupName.isEmpty {
                        Button {
                            stuntGroupState.shouldAutoUpdateName = false
                            stuntGroupState.groupName = ""
                        } label: {
                            Image(systemName: "multiply.circle.fill")
                                .foregroundColor(.secondary)
                        }
                        .buttonStyle(.borderless)
                        .accessibilityLabel("Clear group name")
                    }
                }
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
            // Configure context and team for smart naming
            stuntGroupState.context = viewContext
            stuntGroupState.team = skill?.routine?.team ?? skill?.section?.routine?.team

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
            DifficultyBadge(difficulty: difficulty)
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

