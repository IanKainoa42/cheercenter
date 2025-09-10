import SwiftUI
import CoreData

struct AddSkillView: View {
    let section: Section
    @EnvironmentObject var skillViewModel: SkillViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var selectedCategory: String
    @State private var searchText = ""
    @State private var selectedSkill: OfficialSkill?
    
    init(section: Section) {
        self.section = section
        self._selectedCategory = State(initialValue: Self.getDefaultCategory(for: section))
    }
    
    private static func getDefaultCategory(for section: Section) -> String {
        guard let sectionName = section.name?.lowercased() else { return "All" }
        
        if sectionName.contains("running tumbling") {
            return "Running Tumbling"
        } else if sectionName.contains("standing tumbling") {
            return "Standing Tumbling"
        } else if sectionName.contains("stunt") {
            return "Stunts - Combination/Other"
        } else if sectionName.contains("toss") {
            return "Tosses"
        } else {
            return "All"
        }
    }
    
    private var teamLevel: Int {
        Int(section.routine?.team?.level ?? 1)
    }
    
    private let categories = ["All", "Stunts - Release Style", "Stunts - Inversion Style", "Stunts - Twisting", "Stunts - Combination/Other", "Stunts - Dismount", "Standing Tumbling", "Running Tumbling", "Tosses"]
    
    private var filteredSkills: [OfficialSkill] {
        let allSkills = OfficialSkillsData.shared.getSkillsForLevel(teamLevel)
        debugLog("Team level: \(teamLevel), Found \(allSkills.count) skills")
        
        var filtered = allSkills
        
        if selectedCategory != "All" {
            filtered = filtered.filter { $0.category == selectedCategory }
            debugLog("After category filter (\(selectedCategory)): \(filtered.count) skills")
        }
        
        if !searchText.isEmpty {
            filtered = filtered.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
            debugLog("After search filter (\(searchText)): \(filtered.count) skills")
        }
        
        return filtered
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Header
                VStack(spacing: 16) {
                    Text("Add Official Skill")
                        .font(.title2)
                        .fontWeight(.semibold)
                    
                    Text("Level \(teamLevel) Skills")
                        .font(.headline)
                        .foregroundColor(.secondary)
                        .padding(.horizontal)
                    
                    // Category Picker
                    Picker("Category", selection: $selectedCategory) {
                        ForEach(categories, id: \.self) { category in
                            Text(category)
                                .tag(category)
                        }
                    }
                    .pickerStyle(MenuPickerStyle())
                    .padding(.horizontal)
                    
                    // Search Bar
                    HStack {
                        Image(systemName: "magnifyingglass")
                            .foregroundColor(.secondary)
                        TextField("Search skills...", text: $searchText)
                    }
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(10)
                    .padding(.horizontal)
                }
                .padding()
                .background(Color(.systemBackground))
                
                Divider()
                
                // Skills List
                List(filteredSkills, id: \.name) { skill in
                    SkillRowView(skill: skill) {
                        selectedSkill = skill
                    }
                }
                .listStyle(PlainListStyle())
            }
            .navigationTitle("Add Skill")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(content: {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            })
        }
        .sheet(item: $selectedSkill) { skill in
            SkillConfirmationView(skill: skill, section: section) {
                dismiss()
            }
        }
    }
}

struct SkillRowView: View {
    let skill: OfficialSkill
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(skill.name)
                        .font(.headline)
                        .foregroundColor(.primary)
                        .multilineTextAlignment(.leading)
                    
                    Spacer()
                    
                    Text(skill.difficulty)
                        .font(.caption)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(difficultyColor)
                        .foregroundColor(.white)
                        .cornerRadius(8)
                }
                
                if skill.isSequence, let sequenceSkills = skill.sequenceSkills {
                    Text("Sequence: \(sequenceSkills)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Text(skill.category)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding(.vertical, 4)
        }
        .buttonStyle(PlainButtonStyle())
    }
    
    private var difficultyColor: Color {
        switch skill.difficulty {
        case "Level Appropriate":
            return .green
        case "Advanced Level Appropriate":
            return .orange
        case "Elite Level Appropriate":
            return .red
        default:
            return .gray
        }
    }
}

struct SkillConfirmationView: View {
    let skill: OfficialSkill
    let section: Section
    let onDismiss: () -> Void
    
    @EnvironmentObject var skillViewModel: SkillViewModel
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                Text("Confirm Skill Addition")
                    .font(.title2)
                    .fontWeight(.semibold)
                
                VStack(alignment: .leading, spacing: 12) {
                    Text("Skill: \(skill.name)")
                        .font(.headline)
                    
                    Text("Difficulty: \(skill.difficulty)")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    
                    Text("Category: \(skill.category)")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    
                    if skill.isSequence, let sequenceSkills = skill.sequenceSkills {
                        Text("Sequence: \(sequenceSkills)")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                }
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(12)
                
                Button("Add to Section") {
                    debugLog("Adding skill '\(skill.name)' to section '\(section.name ?? "Unknown")'")
                    
                    let newSkill = Skill(context: section.managedObjectContext!)
                    newSkill.id = UUID()
                    newSkill.name = skill.name
                    newSkill.difficulty = skill.difficulty
                    newSkill.isSequence = skill.isSequence
                    newSkill.sequenceSkills = skill.sequenceSkills
                    newSkill.section = section
                    
                    debugLog("Skill created with ID: \(newSkill.id?.uuidString ?? "nil")")
                    
                    do {
                        try section.managedObjectContext?.save()
                        debugLog("Skill saved successfully", level: .success)
                        onDismiss()
                    } catch {
                        debugLog("Failed to save skill: \(error)", level: .error)
                        debugLog("Error details: \(error.localizedDescription)", level: .error)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.blue)
                .foregroundColor(.white)
                .cornerRadius(12)
                .padding(.horizontal)
                
                Spacer()
            }
            .padding()
            .navigationTitle("Confirm")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(content: {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            })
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
