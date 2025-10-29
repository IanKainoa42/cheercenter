import CoreData
import SwiftUI

struct AddSequenceView: View {
    let routine: Routine
    let onComplete: (String, String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var sequenceName = ""
    @State private var selectedSectionName: String
    @State private var errorMessage: String?

    private let sectionNames: [String]

    init(routine: Routine, onComplete: @escaping (String, String) -> Void) {
        self.routine = routine
        self.onComplete = onComplete
        
        // Fetch available section names for the picker
        let skillService = SkillManagementService(context: routine.managedObjectContext!)
        let allSectionNames = skillService.getSectionNames(for: routine)
        self.sectionNames = allSectionNames.isEmpty ? ["Stunts"] : allSectionNames
        self._selectedSectionName = State(initialValue: allSectionNames.first ?? "Stunts")
    }

    var body: some View {
        NavigationStack {
            List {
                Section("Sequence Details") {
                    TextField("Sequence Name (e.g., Coed Elite)", text: $sequenceName)
                        .autocapitalization(.words)
                        .autocorrectionDisabled()

                    Picker("Assign to Section", selection: $selectedSectionName) {
                        ForEach(sectionNames, id: \.self) { name in
                            Text(name).tag(name)
                        }
                    }
                }

                if let errorMessage {
                    Section {
                        Text(errorMessage)
                            .foregroundColor(.red)
                    }
                }
            }
            .navigationTitle("New Stunt Sequence")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", action: { dismiss() })
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create", action: createSequence)
                        .disabled(sequenceName.isEmpty)
                }
            }
        }
    }

    private func createSequence() {
        guard !sequenceName.isEmpty else {
            errorMessage = "Please enter a valid sequence name."
            return
        }

        // Pass back the new sequence name and the section it belongs to
        onComplete(sequenceName, selectedSectionName)
        dismiss()
    }
}

#if DEBUG
struct AddSequenceView_Previews: PreviewProvider {
    static var previews: some View {
        let context = PersistenceController.preview.container.viewContext
        let routine = Routine(context: context)
        routine.name = "Test Routine"
        
        let skillService = SkillManagementService(context: context)
        _ = skillService.addSkill(to: routine, name: "Test Skill", difficulty: "Level Appropriate", sectionName: "Stunts", sectionNumber: 1)
        _ = skillService.addSkill(to: routine, name: "Test Skill 2", difficulty: "Level Appropriate", sectionName: "Pyramid", sectionNumber: 2)

        return AddSequenceView(routine: routine) { seqName, secName in
            print("Sequence '\(seqName)' created in section '\(secName)'")
        }
    }
}
#endif