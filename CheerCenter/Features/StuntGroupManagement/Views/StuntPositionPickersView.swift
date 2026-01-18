//
//  StuntPositionPickersView.swift
//  CheerCenter
//
//  Created during refactoring on 10/18/25.
//

import CoreData
import SwiftUI

/// Reusable content view for stunt position pickers (without Form wrapper)
struct StuntPositionPickersContent: View {
    let athletes: [Athlete]
    @ObservedObject var stuntGroupState: StuntGroupState

    // swiftlint:disable:next nsmanagedobjectid
    private var assignments: [NSManagedObjectID: StuntRole] {
        stuntGroupState.currentAssignments
    }

    var body: some View {
        Group {
            if !stuntGroupState.isFormValid {
                SwiftUI.Section {
                    Text(stuntGroupState.validationErrorMessage)
                        .foregroundColor(.red)
                        .font(.caption)
                }
            }

            SwiftUI.Section(
                header: Text("Required Positions"),
                footer: switchHelpText
            ) {
                positionPicker(role: .flyer, selectedAthlete: $stuntGroupState.selectedFlyer)
                positionPicker(role: .spotter, selectedAthlete: $stuntGroupState.selectedSpotter)
                positionPicker(role: .mainBase, selectedAthlete: $stuntGroupState.selectedMainBase)
            }

            SwiftUI.Section(
                header: Text("Optional Positions")
            ) {
                positionPicker(role: .sideBase, selectedAthlete: $stuntGroupState.selectedSideBase)
                positionPicker(
                    role: .frontSpot, selectedAthlete: $stuntGroupState.selectedFrontSpot)
            }
        }
    }

    private var switchHelpText: some View {
        Text("Assigning an athlete automatically removes them from their previous position.")
            .font(.caption)
            .foregroundColor(.secondary)
    }

    @ViewBuilder
    private func positionPicker(
        role: StuntRole,
        selectedAthlete: Binding<Athlete?>
    ) -> some View {
        let config = StuntPosition.forRole(role)
        let binding = Binding<Athlete?>(
            get: { selectedAthlete.wrappedValue },
            set: { newValue in
                if let athlete = newValue {
                    stuntGroupState.clearOtherAssignments(for: athlete, excluding: role)
                }
                selectedAthlete.wrappedValue = newValue
            }
        )

        Picker(selection: binding) {
            // MARK: - Picker Content
            if config.isRequired {
                Label {
                    Text("None")
                        .foregroundColor(.red)
                } icon: {
                    Image(systemName: "person.slash")
                        .foregroundColor(.red)
                }
                .tag(nil as Athlete?)
                .accessibilityLabel("Clear selection, required position")
            } else {
                Label {
                    Text("None")
                        .foregroundColor(.secondary)
                } icon: {
                    Image(systemName: "person.slash")
                        .foregroundColor(.secondary)
                }
                .tag(nil as Athlete?)
                .accessibilityLabel("Clear selection")
            }

            ForEach(athletes, id: \.objectID) { athlete in
                // Optimized lookup: use cached map instead of reconstructing it for each row
                let assignedRole = assignments[athlete.objectID]
                let isTaken = assignedRole != nil && assignedRole != role
                let name = AthleteNameFormatter.fullName(for: athlete)
                let roleName = stuntGroupState.getAssignedRole(for: athlete) ?? "Assigned"

                if isTaken {
                    Label {
                        Text("\(name) (Moves from \(roleName))")
                    } icon: {
                        Image(systemName: "arrow.triangle.2.circlepath")
                            .foregroundStyle(.orange)
                    }
                    .tag(athlete as Athlete?)
                } else {
                    Text(name)
                        .tag(athlete as Athlete?)
                }
            }
        } label: {
            HStack {
                Image(systemName: config.icon)
                    .foregroundColor(config.color)
                    .frame(width: 20)
                    .accessibilityHidden(true)
                Text(config.title)
                    .fontWeight(selectedAthlete.wrappedValue != nil ? .semibold : .regular)
            }
        }
        .pickerStyle(.menu)
    }
}

/// Full position picker view that shows all stunt positions within a Form
struct FullStuntPositionPickersView: View {
    let athletes: [Athlete]
    @ObservedObject var stuntGroupState: StuntGroupState
    let isEditing: Bool
    let onDelete: (() -> Void)?

    init(
        athletes: [Athlete],
        stuntGroupState: StuntGroupState,
        isEditing: Bool = false,
        onDelete: (() -> Void)? = nil
    ) {
        self.athletes = athletes
        self.stuntGroupState = stuntGroupState
        self.isEditing = isEditing
        self.onDelete = onDelete
    }

    private var groupNameBinding: Binding<String> {
        Binding(
            get: { stuntGroupState.groupName },
            set: { newValue in
                stuntGroupState.shouldAutoUpdateName = false
                stuntGroupState.groupName = newValue
            }
        )
    }

    var body: some View {
        Form {
            SwiftUI.Section {
                HStack {
                    TextField("Group Name", text: groupNameBinding)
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
            } header: {
                Text("Group Name")
            } footer: {
                if !isEditing {
                    Text(
                        "Name automatically updates when a flyer is selected, unless you customize it."
                    )
                }
            }

            StuntPositionPickersContent(athletes: athletes, stuntGroupState: stuntGroupState)

            if let onDelete = onDelete {
                SwiftUI.Section {
                    Button(role: .destructive, action: onDelete) {
                        HStack {
                            Spacer()
                            Text("Delete Group")
                            Spacer()
                        }
                    }
                }
            }
        }
    }
}
