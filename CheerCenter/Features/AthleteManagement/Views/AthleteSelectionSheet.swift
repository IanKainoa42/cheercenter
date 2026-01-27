import CoreData
import SwiftUI

struct AthleteSelectionSheet: View {
    let skill: Skill
    @Binding var selectedAthletes: Set<Athlete>
    let athletes: [Athlete]
    @EnvironmentObject var skillViewModel: SkillViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext

    @State private var isAssigning = false

    var body: some View {
        NavigationStack {
            if athletes.isEmpty {
                EmptyStateView(
                    systemImage: "person.slash",
                    title: "No athletes available",
                    message: "Add athletes to the team first"
                )
                .navigationTitle("Select Athletes")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { dismiss() }
                    }

                    ToolbarItem(placement: .confirmationAction) {
                        Button("Assign") {
                            assignSelectedAthletes()
                        }
                        .fontWeight(.bold)
                        .disabled(selectedAthletes.isEmpty || isAssigning)
                    }
                }
                .interactiveDismissDisabled()
            } else {
                List {
                    SwiftUI.Section(
                        header: HStack {
                            Text("\(selectedAthletes.count) Selected")
                            Spacer()
                            Button(areAllSelected ? "Deselect All" : "Select All") {
                                toggleSelectAll()
                            }
                            .font(.subheadline)
                        },
                        footer: Text(
                            "Selected athletes will be assigned to \(skill.name ?? "this skill")."
                        )
                    ) {
                        ForEach(athletes, id: \.objectID) { athlete in
                            AthleteSelectionRow(
                                athlete: athlete,
                                isSelected: selectedAthletes.contains(athlete),
                                onToggle: {
                                    toggleAthleteSelection(athlete)
                                },
                                selectionColor: .blue,
                                showFullName: true
                            )
                        }
                    } header: {
                        HStack {
                            Text("\(selectedAthletes.count) Selected")
                            Spacer()
                            Button(action: {
                                toggleSelectAll()
                            }, label: {
                                Text(areAllSelected ? "Deselect All" : "Select All")
                            })
                            .font(.subheadline)
                        }
                    } footer: {
                        Text("Selected athletes will be assigned to \(skill.name ?? "Skill").")
                    }
                }
                .listStyle(PlainListStyle())
                .navigationTitle("Select Athletes")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { dismiss() }
                    }

                    ToolbarItem(placement: .confirmationAction) {
                        Button("Assign") {
                            assignSelectedAthletes()
                        }
                        .fontWeight(.bold)
                        .disabled(selectedAthletes.isEmpty || isAssigning)
                    }
                }
                .interactiveDismissDisabled()
            }
        }
    }

    private var areAllSelected: Bool {
        !athletes.isEmpty && selectedAthletes.count == athletes.count
    }

    private func toggleSelectAll() {
        if areAllSelected {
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

    private func assignSelectedAthletes() {
        guard !selectedAthletes.isEmpty else { return }

        isAssigning = true

        Task {
            await MainActor.run {
                let selectedAthleteObjects = Array(selectedAthletes)
                skillViewModel.bulkAssignAthletes(
                    selectedAthleteObjects, to: [skill], context: viewContext)
                isAssigning = false
                dismiss()
            }
        }
    }
}

#Preview {
    @MainActor func makePreview() -> some View {
        let context = PersistenceController.shared.container.viewContext
        let skill = Skill(context: context)
        skill.id = UUID()
        skill.name = "Liberty"
        skill.difficulty = "Intermediate"
        skill.sectionName = "Stunts"

        let athlete1 = Athlete(context: context)
        athlete1.id = UUID()
        athlete1.name = "Sarah Johnson"

        let athlete2 = Athlete(context: context)
        athlete2.id = UUID()
        athlete2.name = "Mike Smith"

        return AthleteSelectionSheet(
            skill: skill,
            selectedAthletes: .constant(Set<Athlete>()),
            athletes: [athlete1, athlete2]
        )
        .environmentObject(SkillViewModel())
    }
    return makePreview()
}
