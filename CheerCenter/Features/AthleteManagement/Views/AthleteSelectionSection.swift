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
                if !athletes.isEmpty {
                    BulkSelectionButton(
                        isSelectedAll: selectedAthletes.count == athletes.count,
                        action: {
                            if selectedAthletes.count == athletes.count {
                                selectedAthletes.removeAll()
                            } else {
                                selectedAthletes = Set(athletes)
                            }
                        },
                        foregroundColor: AppConfiguration.Colors.primary
                    )
                }
            }
            .padding(.horizontal)

            Text("For: \(skills.lazy.map { $0.name ?? "Unknown" }.joined(separator: ", "))")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .padding(.horizontal)

            if athletes.isEmpty {
                CompactEmptyStateView(
                    message: "No athletes on this team yet",
                    systemImage: "person.3",
                    style: .card
                )
                .frame(maxHeight: 200)
            } else {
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
    }

    private func toggleAthleteSelection(_ athlete: Athlete) {
        if selectedAthletes.contains(athlete) {
            selectedAthletes.remove(athlete)
        } else {
            selectedAthletes.insert(athlete)
        }
    }
}
