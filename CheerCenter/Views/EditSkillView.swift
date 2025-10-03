import SwiftUI
import CoreData

struct EditSkillView: View {
    let skill: Skill
    @EnvironmentObject var skillViewModel: SkillViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var selectedCategory: String
    @State private var searchText = ""
    @State private var selectedSkill: OfficialSkill?
    @State private var availableSkills: [OfficialSkill] = []
    @State private var filteredSkills: [OfficialSkill] = []
    @State private var isLoadingSkills = false
    @State private var showingQuantityEditor = false
    @State private var attemptCount: Int = 1
    @State private var loadingError: String?
    @State private var showingError = false
    
    private var categories: [String] {
        if availableSkills.isEmpty {
            return AppConstants.DefaultCategories.categories
        }
        let allCategories = Set(availableSkills.map { $0.category })
        return [AppConstants.DefaultCategories.all] + allCategories.sorted()
    }
    
    private var teamLevel: Int {
        // Get team level from the skill's routine's team
        guard let team = skill.routine?.team else { return 1 } // Default to level 1
        return Int(team.level)
    }
    
    private var skillType: SkillQuantityType {
        SkillTypeService.shared.determineSkillType(for: skill)
    }
    
    private var currentQuantity: Int {
        SkillTypeService.shared.getCurrentQuantity(for: skill)
    }
    
    private var quantityLabel: String {
        skillType.quantityLabel
    }
    
    private var quantityUnit: String {
        skillType.quantityUnit
    }
    
    private static func getDefaultCategory(for sectionName: String?) -> String {
        guard let sectionName = sectionName?.lowercased() else { return AppConstants.DefaultCategories.all }
        
        switch true {
        case sectionName.contains("running tumbling"):
            return "Running Tumbling"
        case sectionName.contains("standing tumbling"):
            return "Standing Tumbling"
        case sectionName.contains("stunt"):
            return "Stunts - Combination/Other"
        case sectionName.contains("toss"):
            return "Tosses"
        default:
            return AppConstants.DefaultCategories.all
        }
    }
    
    private func updateFilteredSkills() {
        // Handle case where skills are still loading
        guard !availableSkills.isEmpty else {
            filteredSkills = []
            return
        }
        
        var filtered = availableSkills
        
        if selectedCategory != AppConstants.DefaultCategories.all {
            filtered = filtered.filter { $0.category == selectedCategory }
        }
        
        if !searchText.isEmpty {
            filtered = filtered.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
        }
        
        filteredSkills = filtered
    }
    
    init(skill: Skill) {
        self.skill = skill
        self._selectedCategory = State(initialValue: Self.getDefaultCategory(for: skill.sectionName))
    }
    
    private func loadSkills() {
        guard !isLoadingSkills else { return }
        isLoadingSkills = true
        loadingError = nil
        
        OfficialSkillsData.shared.getSkillsForLevel(teamLevel) { skills in
            DispatchQueue.main.async {
                self.isLoadingSkills = false
                self.availableSkills = skills
                self.updateFilteredSkills()
            }
        }
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Current Skill Info Header
                VStack(spacing: 8) {
                    HStack {
                        Text("Current Skill")
                            .font(.headline)
                            .foregroundColor(.secondary)
                        
                        Spacer()
                        
                        Text("Level \(teamLevel) Team")
                            .font(.caption)
                            .foregroundColor(.blue)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color.blue.opacity(0.1))
                            .cornerRadius(6)
                    }
                    
                    HStack {
                        Text(skill.name ?? "Unnamed Skill")
                            .font(.title2)
                            .fontWeight(.bold)
                        
                        if skill.isSequence {
                            Image(systemName: "arrow.triangle.2.circlepath")
                                .foregroundColor(.blue)
                        }
                    }
                    
                    Text(skill.difficulty ?? "Unknown")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 4)
                        .background(Color.gray.opacity(0.15))
                        .cornerRadius(8)
                    
                    if skill.isSequence, let _ = skill.sequenceSkills {
                        SequenceSkillsDisplayView(skill: skill, skillViewModel: skillViewModel)
                    }
                }
                .padding()
                .background(Color.gray.opacity(0.1))
                .cornerRadius(AppConstants.UI.cornerRadius)
                .padding(.horizontal)
                
                // Quantity Editing Section
                VStack(spacing: 12) {
                    HStack {
                        Text("Skill Quantity")
                            .font(.headline)
                            .foregroundColor(.secondary)
                        
                        Spacer()
                        
                        Button("Edit Quantity") {
                            attemptCount = Int(skill.attemptCount)
                            showingQuantityEditor = true
                        }
                        .buttonStyle(SecondaryButtonStyle())
                        .font(.caption)
                    }
                    
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(quantityLabel)
                                .font(.subheadline)
                                .fontWeight(.medium)
                            
                            Text("Current: \(currentQuantity)")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        
                        Spacer()
                        
                        VStack(alignment: .trailing, spacing: 4) {
                            Text("\(currentQuantity)")
                                .font(.title2)
                                .fontWeight(.bold)
                                .foregroundColor(.blue)
                            
                            Text(quantityUnit)
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                }
                .padding()
                .background(Color.blue.opacity(0.05))
                .cornerRadius(AppConstants.UI.cornerRadius)
                .padding(.horizontal)
                
                Divider()
                    .padding(.vertical, 8)
                
                // Skill Selection
                VStack(spacing: 16) {
                    Text("Select New Level \(teamLevel) Skill")
                        .font(.title2)
                        .fontWeight(.semibold)
                    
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
                    .background(Color.gray.opacity(0.1))
                    .cornerRadius(10)
                    .padding(.horizontal)
                }
                .padding()
                .background(Color.clear)
                
                Divider()
                
                // Skills List
                if isLoadingSkills {
                    VStack(spacing: 20) {
                        ProgressView()
                            .scaleEffect(1.2)
                        
                        Text("Loading Level \(teamLevel) skills...")
                            .font(.headline)
                            .foregroundColor(.secondary)
                    }
                    .padding()
                } else if let error = loadingError {
                    VStack(spacing: 20) {
                        Image(systemName: "exclamationmark.triangle")
                            .font(.system(size: 60))
                            .foregroundColor(.red)
                        
                        Text("Failed to load skills")
                            .font(.title2)
                            .foregroundColor(.secondary)
                        
                        Text(error)
                            .font(.body)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                        
                        Button("Retry") {
                            loadSkills()
                        }
                        .buttonStyle(PrimaryButtonStyle())
                    }
                    .padding()
                } else if filteredSkills.isEmpty {
                    VStack(spacing: 20) {
                        Image(systemName: "exclamationmark.triangle")
                            .font(.system(size: 60))
                            .foregroundColor(.secondary)
                        
                        Text("No Level \(teamLevel) skills available")
                            .font(.title2)
                            .foregroundColor(.secondary)
                        
                        Text("Try adjusting your search or category filter")
                            .font(.body)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding()
                } else {
                    List(filteredSkills, id: \.name) { officialSkill in
                        SkillRowView(skill: officialSkill) {
                            selectedSkill = officialSkill
                        }
                    }
                    .listStyle(PlainListStyle())
                }
            }
            .navigationTitle("Edit Skill")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(content: {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            })
        }
        .sheet(item: $selectedSkill) { officialSkill in
            SkillReplacementConfirmationView(skill: officialSkill, currentSkill: skill) {
                dismiss()
            }
            .environmentObject(skillViewModel)
        }
        .sheet(isPresented: $showingQuantityEditor) {
            SkillQuantityEditorView(
                skill: skill,
                skillType: skillType,
                currentQuantity: currentQuantity,
                attemptCount: $attemptCount
            ) {
                showingQuantityEditor = false
            }
            .environmentObject(skillViewModel)
        }
        .onAppear {
            loadSkills()
        }
        .onChange(of: selectedCategory) {
            updateFilteredSkills()
        }
        .onChange(of: searchText) {
            updateFilteredSkills()
        }
        .alert("Error", isPresented: $showingError) {
            Button("OK") { }
        } message: {
            Text(loadingError ?? "An unknown error occurred")
        }
    }
}


#Preview {
    let context = PersistenceController.shared.container.viewContext
    let skill = Skill(context: context)
    skill.id = UUID()
    skill.name = "Back Handspring"
    skill.difficulty = "Level Appropriate"
    
    return EditSkillView(skill: skill)
        .environmentObject(SkillViewModel())
}
