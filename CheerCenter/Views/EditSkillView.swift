import SwiftUI
import CoreData

struct EditSkillView: View {
    let skill: Skill
    @EnvironmentObject var skillViewModel: SkillViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var skillName: String
    @State private var skillDifficulty: String
    @FocusState private var isTextFieldFocused: Bool
    
    init(skill: Skill) {
        self.skill = skill
        self._skillName = State(initialValue: skill.name ?? "")
        self._skillDifficulty = State(initialValue: skill.difficulty ?? "Level Appropriate")
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Skill Name")
                        .font(.headline)
                    
                    TextField("Enter skill name", text: $skillName)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                        .submitLabel(.done)
                        .focused($isTextFieldFocused)
                        .onSubmit {
                            saveChanges()
                        }
                }
                
                VStack(alignment: .leading, spacing: 8) {
                    Text("Difficulty Level")
                        .font(.headline)
                    
                    Picker("Difficulty", selection: $skillDifficulty) {
                        ForEach(skillViewModel.difficultyLevels, id: \.self) { level in
                            Text(level).tag(level)
                        }
                    }
                    .pickerStyle(SegmentedPickerStyle())
                }
                
                Spacer()
            }
            .padding()
            .navigationTitle("Edit Skill")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        saveChanges()
                    }
                    .disabled(skillName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
        .onAppear {
            isTextFieldFocused = true
        }
        .onTapGesture {
            isTextFieldFocused = false
        }
        .ignoresSafeArea(.keyboard, edges: .bottom)
    }
    
    private func saveChanges() {
        let trimmedName = skillName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { return }
        
        skill.name = trimmedName
        skill.difficulty = skillDifficulty
        
        do {
            try skill.managedObjectContext?.save()
            dismiss()
        } catch {
            print("Failed to save skill: \(error)")
        }
    }
}

#Preview {
    let context = PersistenceController.shared.container.viewContext
    let skill = Skill(context: context)
    skill.id = UUID()
    skill.name = "Back Handspring"
    skill.difficulty = "Intermediate"
    
    return EditSkillView(skill: skill)
        .environmentObject(SkillViewModel())
}
