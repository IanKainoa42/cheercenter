//
//  StuntGroupPicker.swift
//  CheerCenter
//
//  Created for architectural standardization.
//

import CoreData
import SwiftUI

/// Standardized picker for selecting a single Stunt Group.
/// Complies with UX standards for "Unassigned" icon and consistent picker styling.
struct StuntGroupPicker: View {
    let title: String
    @Binding var selection: StuntGroup?
    let stuntGroups: [StuntGroup]

    init(_ title: String = "Stunt Group", selection: Binding<StuntGroup?>, stuntGroups: [StuntGroup]) {
        self.title = title
        self._selection = selection
        self.stuntGroups = stuntGroups
    }

    var body: some View {
        Picker(title, selection: $selection) {
            Label {
                Text("Unassigned")
                    .foregroundColor(.secondary)
            } icon: {
                Image(systemName: "person.slash")
                    .foregroundColor(.secondary)
                    .accessibilityHidden(true)
            }
            .tag(nil as StuntGroup?)
            .accessibilityLabel("Unassigned")

            ForEach(stuntGroups, id: \.objectID) { group in
                Text(group.name ?? "Unnamed Group")
                    .tag(group as StuntGroup?)
            }
        }
        .pickerStyle(.menu)
    }
}
