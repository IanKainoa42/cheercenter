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
            VStack(spacing: 16) {
                // Header
                VStack(alignment: .leading, spacing: 8) {
                    Text("Assign Athletes to \(skill.name ?? "Skill")")
                        .font(.headline)

                    Text("Select athletes to assign to this skill")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color.gray.opacity(0.1))
                )

                // Athlete List
                if athletes.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "person.slash")
                            .font(.largeTitle)
                            .foregroundColor(.secondary)

                        Text("No athletes available")
                            .font(.headline)
                            .foregroundColor(.secondary)

                        Text("Add athletes to the team first")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color.gray.opacity(0.1))
                    .cornerRadius(12)
                } else {
                    List {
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
                    }
                    .listStyle(PlainListStyle())
                }

                Spacer()

                // Action Buttons
                VStack(spacing: 12) {
                    Button(action: assignSelectedAthletes) {
                        HStack {
                            if isAssigning {
                                ProgressView()
                                    .scaleEffect(0.8)
                            }
                            Text("Assign Selected Athletes")
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(selectedAthletes.isEmpty || isAssigning)

                    if !selectedAthletes.isEmpty {
                        Button(action: clearSelection) {
                            Text("Clear Selection")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                        .tint(.red)
                    }
                }
            }
            .padding()
            .navigationTitle("Select Athletes")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        assignSelectedAthletes()
                    }
                    .fontWeight(.bold)
                    .disabled(selectedAthletes.isEmpty || isAssigning)
                }
            }
        }
        .interactiveDismissDisabled()
    }

    private func toggleAthleteSelection(_ athlete: Athlete) {
        if selectedAthletes.contains(athlete) {
            selectedAthletes.remove(athlete)
        } else {
            selectedAthletes.insert(athlete)
        }
    }

    private func selectAllAthletes() {
        selectedAthletes = Set(athletes)
    }

    private func clearSelection() {
        selectedAthletes.removeAll()
    }

    private func assignSelectedAthletes() {
        guard !selectedAthletes.isEmpty else { return }

        isAssigning = true

        Task {
            await MainActor.run {
                let selectedAthleteObjects = Array(selectedAthletes)

                // Use the bulk assignment method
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
            selectedAthletes: .constant(Set()),
            athletes: [athlete1, athlete2]
        )
        .environmentObject({ @MainActor in SkillViewModel() }())
    }
    return makePreview()
}
