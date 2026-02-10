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
    @State private var localSelectedAthletes: Set<Athlete> = []

    var body: some View {
        NavigationStack {
            if athletes.isEmpty {
                EmptyStateView(
                    systemImage: "person.slash",
                    title: "No athletes available",
                    message: "Add athletes to the team first"
                )
                .navigationTitle("Assign Athletes")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { dismiss() }
                    }

                    ToolbarItem(placement: .confirmationAction) {
                        assignButton
                    }
                }
                .interactiveDismissDisabled()
            } else {
                List {
                    SwiftUI.Section(
                        header: HStack {
                            Text("\(localSelectedAthletes.count) Selected")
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
                                isSelected: localSelectedAthletes.contains(athlete),
                                onToggle: {
                                    toggleAthleteSelection(athlete)
                                },
                                selectionColor: .blue,
                                showFullName: true
                            )
                        }
                    }
                }
                .listStyle(PlainListStyle())
                .navigationTitle("Assign Athletes")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { dismiss() }
                    }

                    ToolbarItem(placement: .confirmationAction) {
                        assignButton
                    }
                }
                .interactiveDismissDisabled()
            }
        }
        .onAppear {
            localSelectedAthletes = selectedAthletes
        }
    }

    private var assignButton: some View {
        Button(localSelectedAthletes.isEmpty ? "Clear Assignments" : "Assign (\(localSelectedAthletes.count))") {
            assignSelectedAthletes()
        }
        .fontWeight(.bold)
        .disabled(isAssigning)
        .accessibilityLabel(localSelectedAthletes.isEmpty ? "Clear Assignments" : "Assign \(localSelectedAthletes.count) athlete\(localSelectedAthletes.count == 1 ? "" : "s")")
    }

    private var areAllSelected: Bool {
        !athletes.isEmpty && localSelectedAthletes.count == athletes.count
    }

    private func toggleSelectAll() {
        if areAllSelected {
            localSelectedAthletes.removeAll()
        } else {
            localSelectedAthletes = Set(athletes)
        }
    }

    private func toggleAthleteSelection(_ athlete: Athlete) {
        if localSelectedAthletes.contains(athlete) {
            localSelectedAthletes.remove(athlete)
        } else {
            localSelectedAthletes.insert(athlete)
        }
    }

    private func assignSelectedAthletes() {
        isAssigning = true

        Task {
            await MainActor.run {
                // Update parent binding
                selectedAthletes = localSelectedAthletes

                let selectedAthleteObjects = Array(localSelectedAthletes)
                skillViewModel.syncSkillAthletes(
                    selectedAthleteObjects, for: skill, context: viewContext)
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
