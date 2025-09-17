import SwiftUI

struct BulkAddSkillsView: View {
    let routine: Routine
    let sectionName: String
    @EnvironmentObject var skillViewModel: SkillViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    @State private var selectedSkills: Set<String> = []
    @State private var selectedDifficulty: String
    
    private let commonSkills = [
        "Back Handspring", "Roundoff Back Handspring", "Standing Tuck", "Running Tuck",
        "Layout", "Full Twist", "Double Full", "Toe Touch", "Pike Jump", "Hurdler",
        "Scorpion", "Arabesque", "Scale", "Liberty", "Heel Stretch", "Bow and Arrow",
        "Cupie", "Extension", "Prep", "Half", "Full", "Rewind", "Basket Toss",
        "Sponge Toss", "Pop Off", "Cradle", "Dismount", "Pyramid", "Inversion"
    ]
    
    init(routine: Routine, sectionName: String) {
        self.routine = routine
        self.sectionName = sectionName
        self._selectedDifficulty = State(initialValue: SkillViewModel().difficultyLevels.first ?? "Level Appropriate")
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Select Skills to Add")
                        .font(.headline)
                    
                    Text("Choose multiple skills to add to this section at once.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    // Difficulty Selection
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Difficulty Level")
                            .font(.subheadline)
                        
                        Picker("Difficulty", selection: $selectedDifficulty) {
                            ForEach(skillViewModel.difficultyLevels, id: \.self) { level in
                                Text(level).tag(level)
                            }
                        }
                        .pickerStyle(SegmentedPickerStyle())
                    }
                    .padding()
                    .background(Color(UIColor.systemGray6))
                    .cornerRadius(8)
                }
                .padding(.horizontal)
                
                ScrollView {
                    LazyVGrid(columns: [
                        GridItem(.flexible()),
                        GridItem(.flexible())
                    ], spacing: 8) {
                        ForEach(commonSkills, id: \.self) { skill in
                            SkillToggleView(
                                skillName: skill,
                                isSelected: selectedSkills.contains(skill)
                            ) {
                                if selectedSkills.contains(skill) {
                                    selectedSkills.remove(skill)
                                } else {
                                    selectedSkills.insert(skill)
                                }
                            }
                        }
                    }
                    .padding(.horizontal)
                }
                
                if !selectedSkills.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Selected Skills (\(selectedSkills.count))")
                            .font(.headline)
                        
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(Array(selectedSkills).sorted(), id: \.self) { skill in
                                    Text(skill)
                                        .font(.caption)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(Color.blue)
                                        .foregroundColor(.white)
                                        .cornerRadius(8)
                                }
                            }
                            .padding(.horizontal)
                        }
                    }
                    .padding(.horizontal)
                }
            }
            .navigationTitle("Bulk Add Skills")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Add Skills") {
                        addSelectedSkills()
                    }
                    .disabled(selectedSkills.isEmpty)
                }
            }
        }
    }
    
    private func addSelectedSkills() {
        let skillService = FlexibleSkillService(context: viewContext)
        for skillName in selectedSkills {
            _ = skillService.addSkill(to: routine, name: skillName, difficulty: selectedDifficulty, sectionName: sectionName)
        }
        dismiss()
    }
}

struct SkillToggleView: View {
    let skillName: String
    let isSelected: Bool
    let onToggle: () -> Void
    
    var body: some View {
        Button(action: onToggle) {
            HStack {
                Text(skillName)
                    .font(.caption)
                    .lineLimit(1)
                
                Spacer()
                
                if isSelected {
                    Image(systemName: "checkmark")
                        .font(.caption)
                        .foregroundColor(.white)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(isSelected ? Color.blue : Color(.systemGray5))
            .foregroundColor(isSelected ? .white : .primary)
            .cornerRadius(8)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

#Preview {
    let context = PersistenceController.shared.container.viewContext
    let routine = Routine(context: context)
    routine.id = UUID()
    routine.createdDate = Date()
    
    return BulkAddSkillsView(routine: routine, sectionName: "Opening")
        .environmentObject(SkillViewModel())
}
