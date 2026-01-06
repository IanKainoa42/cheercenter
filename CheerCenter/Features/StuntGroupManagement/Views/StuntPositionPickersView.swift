//
//  StuntPositionPickersView.swift
//  CheerCenter
//
//  Created during refactoring on 10/18/25.
//

import CoreData
import SwiftUI
import CoreData

/// Full position picker view that shows all stunt positions
struct FullStuntPositionPickersView: View {
    let athletes: [Athlete]
    @ObservedObject var stuntGroupState: StuntGroupState
    var groupName: String? = nil

    // swiftlint:disable:next nsmanagedobjectid
    private var assignments: [NSManagedObjectID: StuntRole] {
        stuntGroupState.currentAssignments
    }

    var body: some View {
        SwiftUI.Form {
            if let groupName {
                SwiftUI.Section {
                    Text(groupName)
                } header: {
                    Text("Group Name")
                }
            }

            if stuntGroupState.hasDuplicateAssignments {
                SwiftUI.Section {
                    Text(stuntGroupState.validationErrorMessage)
                        .foregroundColor(.red)
                        .font(.caption)
                }
            }

            SwiftUI.Section("Required Positions") {
                positionPicker(
                    role: .flyer,
                    title: "Flyer",
                    selectedAthlete: $stuntGroupState.selectedFlyer,
                    color: .blue,
                    icon: "person.fill"
                )

                positionPicker(
                    role: .spotter,
                    title: "Spotter",
                    selectedAthlete: $stuntGroupState.selectedSpotter,
                    color: .green,
                    icon: "person.fill"
                )

                positionPicker(
                    role: .mainBase,
                    title: "Main Base",
                    selectedAthlete: $stuntGroupState.selectedMainBase,
                    color: .orange,
                    icon: "person.fill"
                )
            }

            SwiftUI.Section("Optional Positions") {
                positionPicker(
                    role: .sideBase,
                    title: "Side Base",
                    selectedAthlete: $stuntGroupState.selectedSideBase,
                    color: .purple,
                    icon: "person.fill"
                )

                positionPicker(
                    role: .frontSpot,
                    title: "Front Spot",
                    selectedAthlete: $stuntGroupState.selectedFrontSpot,
                    color: .red,
                    icon: "person.fill"
                )
            }

        }
    }

    @ViewBuilder
    private func positionPicker(
        role: StuntRole,
        title: String,
        selectedAthlete: Binding<Athlete?>,
        color: Color,
        icon: String
    ) -> some View {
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
            // Using Label to provide visual cues in the picker list
            Label("None", systemImage: "xmark.circle")
                .tag(nil as Athlete?)
                .accessibilityLabel("Clear selection")

            ForEach(athletes, id: \.objectID) { athlete in
                // Optimized lookup: use cached map instead of reconstructing it for each row
                let assignedRole = assignments[athlete.objectID]
                let isTaken = assignedRole != nil && assignedRole != role
                let name = athlete.name ?? "Unknown Athlete"
                let roleName = stuntGroupState.getAssignedRole(for: athlete) ?? "Assigned"

                if isTaken {
                    Label {
                        Text("\(name) (Switch from \(roleName))")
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
                Image(systemName: icon)
                    .foregroundColor(color)
                    .frame(width: 20)
                    .accessibilityHidden(true)
                Text(title)
                    .fontWeight(selectedAthlete.wrappedValue != nil ? .semibold : .regular)
            }
        }
    }
}
