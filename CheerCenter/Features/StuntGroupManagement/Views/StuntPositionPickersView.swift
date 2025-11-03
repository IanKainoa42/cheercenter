//
//  StuntPositionPickersView.swift
//  CheerCenter
//
//  Created during refactoring on 10/18/25.
//

import CoreData
import SwiftUI

/// Displays interactive pickers that assign athletes to stunt group positions.
struct StuntPositionPickersView: View {
    let athletes: [NSManagedObject]
    @Binding var assignment: NSManagedObject?
    
    // We need bindings for each position, but the current implementation only passes one
    // For now, this will show all position pickers using the viewModel's state
    // This view should be refactored to accept all position bindings
    
    var body: some View {
        Text("Position pickers need to be connected to ViewModel state")
            .foregroundColor(.secondary)
    }
}

/// Full position picker view that shows all stunt positions
struct FullStuntPositionPickersView: View {
    let athletes: [Athlete]
    @ObservedObject var stuntGroupState: StuntGroupState
    let athleteLookup: [NSManagedObjectID: Athlete]
    
    var body: some View {
        SwiftUI.Form {
            SwiftUI.Section("Required Positions") {
                positionPicker(
                    title: "Flyer",
                    selectedId: $stuntGroupState.selectedFlyerId,
                    color: .blue,
                    icon: "person.fill"
                )
                
                positionPicker(
                    title: "Spotter",
                    selectedId: $stuntGroupState.selectedSpotterId,
                    color: .green,
                    icon: "person.fill"
                )
                
                positionPicker(
                    title: "Main Base",
                    selectedId: $stuntGroupState.selectedMainBaseId,
                    color: .orange,
                    icon: "person.fill"
                )
            }
            
            SwiftUI.Section("Optional Positions") {
                positionPicker(
                    title: "Side Base",
                    selectedId: $stuntGroupState.selectedSideBaseId,
                    color: .purple,
                    icon: "person.fill"
                )
                
                positionPicker(
                    title: "Front Spot",
                    selectedId: $stuntGroupState.selectedFrontSpotId,
                    color: .red,
                    icon: "person.fill"
                )
            }
            
            if stuntGroupState.hasAnyAssignments {
                SwiftUI.Section("Summary") {
                    if let flyerId = stuntGroupState.selectedFlyerId,
                       let flyer = athleteLookup[flyerId] {
                        LabeledContent("Flyer") {
                            Text(flyer.name ?? "Unknown")
                                .foregroundColor(.secondary)
                        }
                    }
                    if let spotterId = stuntGroupState.selectedSpotterId,
                       let spotter = athleteLookup[spotterId] {
                        LabeledContent("Spotter") {
                            Text(spotter.name ?? "Unknown")
                                .foregroundColor(.secondary)
                        }
                    }
                    if let mainBaseId = stuntGroupState.selectedMainBaseId,
                       let mainBase = athleteLookup[mainBaseId] {
                        LabeledContent("Main Base") {
                            Text(mainBase.name ?? "Unknown")
                                .foregroundColor(.secondary)
                        }
                    }
                    if let sideBaseId = stuntGroupState.selectedSideBaseId,
                       let sideBase = athleteLookup[sideBaseId] {
                        LabeledContent("Side Base") {
                            Text(sideBase.name ?? "Unknown")
                                .foregroundColor(.secondary)
                        }
                    }
                    if let frontSpotId = stuntGroupState.selectedFrontSpotId,
                       let frontSpot = athleteLookup[frontSpotId] {
                        LabeledContent("Front Spot") {
                            Text(frontSpot.name ?? "Unknown")
                                .foregroundColor(.secondary)
                        }
                    }
                }
            }
        }
    }
    
    @ViewBuilder
    private func positionPicker(
        title: String,
        selectedId: Binding<NSManagedObjectID?>,
        color: Color,
        icon: String
    ) -> some View {
        Picker(selection: selectedId) {
            Text("None").tag(nil as NSManagedObjectID?)
            ForEach(athletes, id: \.objectID) { athlete in
                Text(athlete.name ?? "Unknown Athlete")
                    .tag(athlete.objectID as NSManagedObjectID?)
            }
        } label: {
            HStack {
                Image(systemName: icon)
                    .foregroundColor(color)
                    .frame(width: 20)
                Text(title)
                    .fontWeight(selectedId.wrappedValue != nil ? .semibold : .regular)
            }
        }
    }
}

