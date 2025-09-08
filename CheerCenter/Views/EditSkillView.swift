import SwiftUI
import CoreData

struct EditSkillView: View {
    let skill: Skill
    @EnvironmentObject var skillViewModel: SkillViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var skillName: String
    @State private var skillDifficulty: String
    @State private var isNameCustomized: Bool = false
    @FocusState private var isTextFieldFocused: Bool
    
    init(skill: Skill) {
        self.skill = skill
        self._skillName = State(initialValue: skill.name ?? "")
        self._skillDifficulty = State(initialValue: skill.difficulty ?? "Level Appropriate")
        // Check if the name has been customized (doesn't match the difficulty level)
        self._isNameCustomized = State(initialValue: !isNameMatchingDifficulty(skill.name ?? "", skill.difficulty ?? "Level Appropriate"))
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Skill Name")
                            .font(.headline)
                        
                        Spacer()
                        
                        Toggle("Customize", isOn: $isNameCustomized)
                            .font(.caption)
                    }
                    
                    TextField("Enter skill name", text: $skillName)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                        .submitLabel(.done)
                        .focused($isTextFieldFocused)
                        .onSubmit {
                            saveChanges()
                        }
                        .onChange(of: skillName) { _, _ in
                            // Mark as customized when user types
                            isNameCustomized = true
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
                    .onChange(of: skillDifficulty) { _, newDifficulty in
                        // Only auto-update name if it hasn't been customized
                        if !isNameCustomized {
                            skillName = getDefaultNameForDifficulty(newDifficulty)
                        }
                    }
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
        
        // Use the SkillViewModel's update method for better performance
        skillViewModel.updateSkill(skill, name: trimmedName, difficulty: skillDifficulty, isNameCustomized: isNameCustomized)
        dismiss()
    }
    
    // MARK: - Helper Functions
    
    /// Get the default name for a given difficulty level
    private func getDefaultNameForDifficulty(_ difficulty: String) -> String {
        switch difficulty {
        case "Level Appropriate":
            return "Level Appropriate Skill"
        case "Advanced Level Appropriate":
            return "Advanced Level Appropriate Skill"
        case "Elite Level Appropriate":
            return "Elite Level Appropriate Skill"
        default:
            return difficulty
        }
    }
    
    /// Check if the current name matches the difficulty level (i.e., hasn't been customized)
    private func isNameMatchingDifficulty(_ name: String, _ difficulty: String) -> Bool {
        let expectedName = getDefaultNameForDifficulty(difficulty)
        return name == expectedName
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
