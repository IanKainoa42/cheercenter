import SwiftUI

struct AddSkillView: View {
    let section: Section
    @EnvironmentObject var skillViewModel: SkillViewModel
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Skill Name")
                        .font(.headline)
                    TextField("Enter skill name", text: $skillViewModel.newSkillName)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                        .submitLabel(.done)
                        .onSubmit {
                            if !skillViewModel.newSkillName.isEmpty {
                                skillViewModel.addSkill(to: section, name: skillViewModel.newSkillName, difficulty: skillViewModel.newSkillDifficulty)
                                dismiss()
                            }
                        }
                }
                
                VStack(alignment: .leading, spacing: 8) {
                    Text("Difficulty Level")
                        .font(.headline)
                    Picker("Difficulty", selection: $skillViewModel.newSkillDifficulty) {
                        ForEach(skillViewModel.difficultyLevels, id: \.self) { level in
                            Text(level).tag(level)
                        }
                    }
                    .pickerStyle(SegmentedPickerStyle())
                }
                
                VStack(alignment: .leading, spacing: 8) {
                    Text("Common Cheerleading Skills:")
                        .font(.headline)
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text("• Back Handspring")
                        Text("• Roundoff Back Handspring")
                        Text("• Standing Tuck")
                        Text("• Running Tuck")
                        Text("• Layout")
                        Text("• Full Twist")
                        Text("• Double Full")
                        Text("• Toe Touch")
                        Text("• Pike Jump")
                        Text("• Hurdler")
                    }
                    .font(.caption)
                    .foregroundColor(.secondary)
                }
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(8)
                .padding(.horizontal)
                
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
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Add") {
                        skillViewModel.addSkill(to: section, name: skillViewModel.newSkillName, difficulty: skillViewModel.newSkillDifficulty)
                        dismiss()
                    }
                    .disabled(skillViewModel.newSkillName.isEmpty)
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
