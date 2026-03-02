import CoreData
import Foundation
import SwiftUI

struct AthleteSelectionSection: View {
    let skills: [Skill]
    let athletes: [Athlete]
    @Binding var selectedAthletes: Set<NSManagedObjectID>

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Select Athletes")
                    .font(.headline)
                    .foregroundColor(AppConfiguration.Colors.primary)
                Spacer()
                Button(action: {
                    if selectedAthletes.count == athletes.count {
                        selectedAthletes.removeAll()
                    } else {
                        selectedAthletes = Set(athletes.map { $0.objectID })
                    }
                }, label: {
                    Text(selectedAthletes.count == athletes.count ? "Deselect All" : "Select All")
                })
                .font(.caption)
                .foregroundColor(AppConfiguration.Colors.primary)
            }
            .padding(.horizontal)

            Text("For: \(skills.map { $0.name ?? "Unknown" }.joined(separator: ", "))")
                .font(.caption)
                .foregroundColor(.secondary)
                .padding(.horizontal)

            List {
                ForEach(athletes, id: \.objectID) { athlete in
                    AthleteSelectionRow(
                        athlete: athlete,
                        isSelected: selectedAthletes.contains(athlete.objectID),
                        onToggle: { toggleAthleteSelection(athlete) },
                        selectionColor: AppConfiguration.Colors.primary,
                        showFullName: false
                    )
                }
            }
            .frame(maxHeight: 200)
        }
    }

    private func toggleAthleteSelection(_ athlete: Athlete) {
        if selectedAthletes.contains(athlete.objectID) {
            selectedAthletes.remove(athlete.objectID)
        } else {
            selectedAthletes.insert(athlete.objectID)
        }
    }
}
