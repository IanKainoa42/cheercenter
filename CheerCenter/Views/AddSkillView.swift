import SwiftUI
import CoreData

struct AddSkillView: View {
    let section: Section
    @EnvironmentObject var skillViewModel: SkillViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var selectedSkillType: String = ""
    @State private var selectedDifficulty: String = ""
    @State private var showingDifficultySelection = false
    @State private var showingSequenceInput = false
    @State private var sequenceSkills = ""
    @State private var sequenceName = ""
    
    private let skillTypes = [
        "Running Tumbling",
        "Standing Tumbling", 
        "Stunt",
        "Max Stunt",
        "Stunt Only",
        "Jump",
        "Toss",
        "Pyramid",
        "Dance"
    ]
    
    private var canCreateSequence: Bool {
        selectedSkillType == "Max Stunt" || selectedSkillType == "Stunt Only"
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 30) {
                Text("Add Skill to \(section.name ?? "Section")")
                    .font(.title2)
                    .fontWeight(.semibold)
                    .multilineTextAlignment(.center)
                
                if !showingDifficultySelection {
                    VStack(spacing: 20) {
                        Text("Select Skill Type")
                            .font(.headline)
                        
                        VStack(spacing: 12) {
                            ForEach(skillTypes, id: \.self) { skillType in
                                Button(action: {
                                    selectedSkillType = skillType
                                    showingDifficultySelection = true
                                }) {
                                    HStack {
                                        Text(skillType)
                                            .font(.headline)
                                            .foregroundColor(.white)
                                        Spacer()
                                    }
                                    .padding()
                                    .background(Color.blue)
                                    .cornerRadius(12)
                                }
                            }
                        }
                    }
                } else if !showingSequenceInput {
                    VStack(spacing: 20) {
                        Text("\(selectedSkillType) - Select Difficulty")
                            .font(.headline)
                        
                        VStack(spacing: 12) {
                            ForEach(skillViewModel.difficultyLevels, id: \.self) { level in
                                Button(action: {
                                    selectedDifficulty = level
                                    if canCreateSequence {
                                        showingSequenceInput = true
                                    } else {
                                        let skillName = "\(selectedSkillType) - \(level)"
                                        skillViewModel.addSkill(to: section, name: skillName, difficulty: level)
                                        dismiss()
                                    }
                                }) {
                                    HStack {
                                        Text(level)
                                            .font(.headline)
                                            .foregroundColor(.white)
                                        Spacer()
                                        if canCreateSequence {
                                            Image(systemName: "arrow.right")
                                                .foregroundColor(.white)
                                        }
                                    }
                                    .padding()
                                    .background(Color.blue)
                                    .cornerRadius(12)
                                }
                            }
                        }
                        
                        Button("Back to Skill Types") {
                            showingDifficultySelection = false
                            selectedSkillType = ""
                        }
                        .foregroundColor(.blue)
                        .padding()
                    }
                } else {
                    VStack(spacing: 20) {
                        Text("Create \(selectedSkillType) Sequence")
                            .font(.headline)
                        
                        VStack(spacing: 16) {
                            TextField("Sequence Name (e.g., Triple ELA)", text: $sequenceName)
                                .textFieldStyle(RoundedBorderTextFieldStyle())
                            
                            TextField("Skills (e.g., ELA+ALA+ELA)", text: $sequenceSkills)
                                .textFieldStyle(RoundedBorderTextFieldStyle())
                            
                            Text("Enter skills separated by + (e.g., ELA+ALA+ELA)")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        
                        HStack(spacing: 16) {
                            Button("Create Sequence") {
                                let skillName = sequenceName.isEmpty ? "\(selectedSkillType) - \(selectedDifficulty)" : sequenceName
                                skillViewModel.addSkillSequence(to: section, name: skillName, difficulty: selectedDifficulty, sequenceSkills: sequenceSkills)
                                dismiss()
                            }
                            .disabled(sequenceSkills.isEmpty)
                            .padding()
                            .background(sequenceSkills.isEmpty ? Color.gray : Color.green)
                            .foregroundColor(.white)
                            .cornerRadius(12)
                            
                            Button("Single Skill") {
                                let skillName = "\(selectedSkillType) - \(selectedDifficulty)"
                                skillViewModel.addSkill(to: section, name: skillName, difficulty: selectedDifficulty)
                                dismiss()
                            }
                            .padding()
                            .background(Color.blue)
                            .foregroundColor(.white)
                            .cornerRadius(12)
                        }
                        
                        Button("Back to Difficulty") {
                            showingSequenceInput = false
                            sequenceSkills = ""
                            sequenceName = ""
                        }
                        .foregroundColor(.blue)
                        .padding()
                    }
                }
                
                Spacer()
            }
            .padding()
            .navigationTitle("Add Skill")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
        }
    }
}

#Preview {
    let context = PersistenceController.shared.container.viewContext
    let section = Section(context: context)
    section.id = UUID()
    section.name = "Opening"
    section.order = 0
    
    return AddSkillView(section: section)
        .environmentObject(SkillViewModel())
}
