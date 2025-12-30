//
//  StuntPositionPickersView.swift
//  CheerCenter
//
//  Created during refactoring on 10/18/25.
//

import SwiftUI

/// Full position picker view that shows all stunt positions
struct FullStuntPositionPickersView: View {
    let athletes: [Athlete]
    @ObservedObject var stuntGroupState: StuntGroupState
    var groupName: String? = nil

    var body: some View {
        SwiftUI.Form {
            if let groupName {
                SwiftUI.Section {
                    Text(groupName)
                } header: {
                    Text("Group Name")
                }
            }

            SwiftUI.Section("Required Positions") {
                positionPicker(
                    title: "Flyer",
                    selectedAthlete: $stuntGroupState.selectedFlyer,
                    color: .blue,
                    icon: "person.fill"
                )

                positionPicker(
                    title: "Spotter",
                    selectedAthlete: $stuntGroupState.selectedSpotter,
                    color: .green,
                    icon: "person.fill"
                )

                positionPicker(
                    title: "Main Base",
                    selectedAthlete: $stuntGroupState.selectedMainBase,
                    color: .orange,
                    icon: "person.fill"
                )
            }

            SwiftUI.Section("Optional Positions") {
                positionPicker(
                    title: "Side Base",
                    selectedAthlete: $stuntGroupState.selectedSideBase,
                    color: .purple,
                    icon: "person.fill"
                )

                positionPicker(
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
        title: String,
        selectedAthlete: Binding<Athlete?>,
        color: Color,
        icon: String
    ) -> some View {
        Picker(selection: selectedAthlete) {
            Text("Unassigned").tag(nil as Athlete?)
            ForEach(athletes, id: \.objectID) { athlete in
                Text(athlete.name ?? "Unknown Athlete")
                    .tag(athlete as Athlete?)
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
