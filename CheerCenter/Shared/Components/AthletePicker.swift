//
//  AthletePicker.swift
//  CheerCenter
//
//  Created for architectural standardization.
//

import CoreData
import SwiftUI

/// Standardized picker for selecting a single athlete.
/// Complies with UX standards for "None" icon and name formatting.
struct AthletePicker: View {
    let title: String
    @Binding var selection: Athlete?
    let athletes: [Athlete]

    init(_ title: String = "Athlete", selection: Binding<Athlete?>, athletes: [Athlete]) {
        self.title = title
        self._selection = selection
        self.athletes = athletes
    }

    var body: some View {
        Picker(title, selection: $selection) {
            Label {
                Text("None")
                    .foregroundColor(.secondary)
            } icon: {
                Image(systemName: "person.circle.slash")
                    .foregroundColor(.secondary)
            }
            .tag(nil as Athlete?)
            .accessibilityLabel("Clear selection")

            ForEach(athletes, id: \.objectID) { athlete in
                Text(AthleteNameFormatter.fullName(for: athlete))
                    .tag(athlete as Athlete?)
            }
        }
        .pickerStyle(.menu)
    }
}
