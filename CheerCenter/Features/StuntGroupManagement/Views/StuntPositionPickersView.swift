//
//  StuntPositionPickersView.swift
//  CheerCenter
//
//  Created during refactoring on 10/18/25.
//

import CoreData
import SwiftUI
import UIKit

/// Reusable content view for stunt position pickers (without Form wrapper)
struct StuntPositionPickersContent: View {
    let athletes: [Athlete]
    @ObservedObject var stuntGroupState: StuntGroupState

    var body: some View {
        // Compute assignments once for the entire view update to avoid O(N^2) in the loop
        // swiftlint:disable:next nsmanagedobjectid
        let assignments = stuntGroupState.currentAssignments

        let requiredFilled = (stuntGroupState.selectedFlyer != nil ? 1 : 0) +
            (stuntGroupState.selectedSpotter != nil ? 1 : 0) +
            (stuntGroupState.selectedMainBase != nil ? 1 : 0)

        let optionalFilled = (stuntGroupState.selectedSideBase != nil ? 1 : 0) +
            (stuntGroupState.selectedFrontSpot != nil ? 1 : 0)

        Group {
            if let message = stuntGroupState.criticalValidationMessage {
                SwiftUI.Section {
                    Label(message, systemImage: "exclamationmark.triangle.fill")
                        .font(.footnote)
                        .foregroundColor(.red)
                        .multilineTextAlignment(.leading)
                        .accessibilityLabel("Validation Error: \(message)")
                }
                .listRowBackground(Color.red.opacity(0.08))
            }

            SwiftUI.Section(
                header: Text("Required Positions (\(requiredFilled)/3)"),
                footer: sectionFooter(isRequired: true, filledCount: requiredFilled)
            ) {
                positionPicker(
                    role: .flyer,
                    selectedAthlete: $stuntGroupState.selectedFlyer,
                    assignments: assignments
                )
                positionPicker(
                    role: .spotter,
                    selectedAthlete: $stuntGroupState.selectedSpotter,
                    assignments: assignments
                )
                positionPicker(
                    role: .mainBase,
                    selectedAthlete: $stuntGroupState.selectedMainBase,
                    assignments: assignments
                )
            }

            SwiftUI.Section(
                header: Text("Optional Positions (\(optionalFilled)/2)"),
                footer: sectionFooter(isRequired: false, filledCount: optionalFilled)
            ) {
                positionPicker(
                    role: .sideBase,
                    selectedAthlete: $stuntGroupState.selectedSideBase,
                    assignments: assignments
                )
                positionPicker(
                    role: .frontSpot,
                    selectedAthlete: $stuntGroupState.selectedFrontSpot,
                    assignments: assignments
                )
            }

            if !assignments.isEmpty {
                SwiftUI.Section {
                    // Empty section body
                } footer: {
                    Text("Assigning an athlete from another position will automatically switch them here.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
    }

    @ViewBuilder
    private func sectionFooter(isRequired: Bool, filledCount: Int) -> some View {
        if isRequired && filledCount < 3 {
            Text("A Flyer, Spotter, and Main Base are required to save this group.")
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }

    @ViewBuilder
    private func positionPicker(
        role: StuntRole,
        selectedAthlete: Binding<Athlete?>,
        // swiftlint:disable:next nsmanagedobjectid
        assignments: [NSManagedObjectID: StuntRole]
    ) -> some View {
        let config = StuntPosition.forRole(role)
        let binding = Binding<Athlete?>(
            get: { selectedAthlete.wrappedValue },
            set: { newValue in
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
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
                    Text("Unassigned (Required)")
                        .foregroundColor(.red)
                } icon: {
                    Image(systemName: "person.slash")
                        .foregroundColor(.red)
                }
                .tag(nil as Athlete?)
                .accessibilityLabel("Unassigned, required")
            } else {
                Label {
                    Text("Unassigned")
                        .foregroundColor(.secondary)
                } icon: {
                    Image(systemName: "person.slash")
                        .foregroundColor(.secondary)
                }
                .tag(nil as Athlete?)
                .accessibilityLabel("Unassigned")
            }

            ForEach(athletes, id: \.objectID) { athlete in
                // Optimized lookup: use passed map instead of reconstructing it for each row
                let assignedRole = assignments[athlete.objectID]
                let isTaken = assignedRole != nil && assignedRole != role
                let name = AthleteNameFormatter.fullName(for: athlete)
                // Check if athlete is in another group (using the pre-calculated map)
                let otherGroupName = stuntGroupState.otherAssignments[athlete.objectID]

                if isTaken, let assignedRole {
                    let roleName = StuntPosition.forRole(assignedRole).title
                    Label {
                        Text("\(name) (Switch from \(roleName))")
                    } icon: {
                        Image(systemName: "arrow.triangle.2.circlepath")
                            .foregroundStyle(.orange)
                    }
                    .tag(athlete as Athlete?)
                } else if let otherGroup = otherGroupName {
                    Label {
                        Text("\(name) • In \(otherGroup)")
                    } icon: {
                        Image(systemName: "person.2.fill")
                            .foregroundStyle(.secondary)
                    }
                    .tag(athlete as Athlete?)
                } else {
                    Label {
                        Text(name)
                    } icon: {
                        Image(systemName: "person.fill")
                            .foregroundColor(config.color)
                    }
                    .tag(athlete as Athlete?)
                }
            }
        } label: {
            HStack {
                Image(systemName: config.icon)
                    .foregroundColor((config.isRequired && selectedAthlete.wrappedValue == nil) ? .red : config.color)
                    .frame(width: 20)
                    .accessibilityHidden(true)
                Text(config.title)
                    .fontWeight(selectedAthlete.wrappedValue != nil ? .semibold : .regular)
            }
        }
        .pickerStyle(.menu)
    }
}

/// Reusable content for Stunt Group Form (Group Name, Pickers, Delete).
/// Intended to be placed inside a Form (managed by parent or ModalFormContainer).
struct StuntGroupFormContent<Header: View>: View {
    let athletes: [Athlete]
    @ObservedObject var stuntGroupState: StuntGroupState
    let isEditing: Bool
    let onDelete: (() -> Void)?
    let header: Header

    init(
        athletes: [Athlete],
        stuntGroupState: StuntGroupState,
        isEditing: Bool = false,
        onDelete: (() -> Void)? = nil,
        @ViewBuilder header: () -> Header
    ) {
        self.athletes = athletes
        self.stuntGroupState = stuntGroupState
        self.isEditing = isEditing
        self.onDelete = onDelete
        self.header = header()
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
        Group {
            header

            SwiftUI.Section {
                HStack {
                    TextField("Group Name", text: groupNameBinding)
                        .textInputAutocapitalization(.words)
                        .submitLabel(.done)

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
                if stuntGroupState.groupName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Text("Group Name is required.")
                        .foregroundColor(.red)
                        .font(.caption)
                } else if stuntGroupState.shouldAutoUpdateName {
                    Text("Name automatically updates based on the selected Flyer.")
                } else {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Auto-naming is disabled (using custom name).")
                            .foregroundColor(.secondary)

                        Button("Re-enable Auto-Naming") {
                            stuntGroupState.resetAutoNaming()
                        }
                        .font(.caption)
                    }
                    .font(.caption)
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

extension StuntGroupFormContent where Header == EmptyView {
    init(
        athletes: [Athlete],
        stuntGroupState: StuntGroupState,
        isEditing: Bool = false,
        onDelete: (() -> Void)? = nil
    ) {
        self.init(
            athletes: athletes,
            stuntGroupState: stuntGroupState,
            isEditing: isEditing,
            onDelete: onDelete
        ) { EmptyView() }
    }
}

/// Full position picker view that shows all stunt positions within a Form
/// Preserved for backward compatibility with pushed views (e.g. EditStuntGroupView).
struct FullStuntPositionPickersView<Header: View>: View {
    let athletes: [Athlete]
    @ObservedObject var stuntGroupState: StuntGroupState
    let isEditing: Bool
    let onDelete: (() -> Void)?
    let header: Header

    init(
        athletes: [Athlete],
        stuntGroupState: StuntGroupState,
        isEditing: Bool = false,
        onDelete: (() -> Void)? = nil,
        @ViewBuilder header: () -> Header
    ) {
        self.athletes = athletes
        self.stuntGroupState = stuntGroupState
        self.isEditing = isEditing
        self.onDelete = onDelete
        self.header = header()
    }

    var body: some View {
        Form {
            StuntGroupFormContent(
                athletes: athletes,
                stuntGroupState: stuntGroupState,
                isEditing: isEditing,
                onDelete: onDelete
            ) {
                header
            }
        }
        .scrollDismissesKeyboard(.interactively)
    }
}

extension FullStuntPositionPickersView where Header == EmptyView {
    init(
        athletes: [Athlete],
        stuntGroupState: StuntGroupState,
        isEditing: Bool = false,
        onDelete: (() -> Void)? = nil
    ) {
        self.init(
            athletes: athletes,
            stuntGroupState: stuntGroupState,
            isEditing: isEditing,
            onDelete: onDelete
        ) { EmptyView() }
    }
}
