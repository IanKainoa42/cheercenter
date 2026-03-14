import CoreData
import Foundation
import SwiftUI
import UIKit

struct AthleteSelectionSection: View {
    let skills: [Skill]
    let athletes: [Athlete]
    @Binding var selectedAthletes: Set<Athlete>

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Select Athletes")
                    .font(.headline)
                    .foregroundColor(AppConfiguration.Colors.primary)
                Spacer()
                Button(action: {
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                    if selectedAthletes.count == athletes.count {
                        selectedAthletes.removeAll()
                    } else {
                        selectedAthletes = Set(athletes)
                    }
                }, label: {
                    Text(selectedAthletes.count == athletes.count ? "Deselect All" : "Select All")
                        .font(.subheadline)
                        .foregroundColor(AppConfiguration.Colors.primary)
                        .frame(minWidth: 44, minHeight: 44)
                        .contentShape(Rectangle())
                })
            }
            .padding(.horizontal)

            Text("For: \(skills.lazy.map { $0.name ?? "Unknown" }.joined(separator: ", "))")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .padding(.horizontal)

            List {
                ForEach(athletes, id: \.objectID) { athlete in
                    AthleteSelectionRow(
                        athlete: athlete,
                        isSelected: selectedAthletes.contains(athlete),
                        onToggle: { toggleAthleteSelection(athlete) },
                        showFullName: false
                    )
                }
            }
            .frame(maxHeight: 200)
        }
    }

    private func toggleSelectAll() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        if selectedAthletes.count == athletes.count {
            selectedAthletes.removeAll()
        } else {
            selectedAthletes = Set(athletes)
        }
    }

    private func toggleAthleteSelection(_ athlete: Athlete) {
        if selectedAthletes.contains(athlete) {
            selectedAthletes.remove(athlete)
        } else {
            selectedAthletes.insert(athlete)
        }
    }
}
