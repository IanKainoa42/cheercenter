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
    @State private var isLoadingSkills = false
    @State private var showingQuantityEditor = false
    @State private var attemptCount: Int = 1
    @FocusState private var isSearchFieldFocused: Bool
    
    @State private var skillLoadingError: String?
    
    // MARK: - Computed Properties
    
    private var categories: [String] {
        if availableSkills.isEmpty {
            return AppConstants.DefaultCategories.categories
        }
        let allCategories = Set(availableSkills.map { $0.category })
        return [AppConstants.DefaultCategories.all] + allCategories.sorted()
    }
    
    private var currentTeamLevel: Int {
        // Get team level from the skill's routine's team
        guard let team = skill.routine?.team else { 
            return AppConstants.DefaultTeamLevel.level1 
        }
        return Int(team.level)
    }
    
    private var filteredSkills: [OfficialSkill] {
        availableSkills.filter { skill in
            let categoryMatch = selectedCategory == AppConstants.DefaultCategories.all || 
                               skill.category == selectedCategory
            let searchMatch = searchText.isEmpty || 
                             skill.name.localizedCaseInsensitiveContains(searchText)
            return categoryMatch && searchMatch
        }
    }
    
    private var skillTypeInfo: SkillTypeInfo {
        let skillType = SkillTypeService.shared.determineSkillType(for: skill)
        let currentQuantity = SkillTypeService.shared.calculateCurrentQuantity(for: skill)
        return SkillTypeInfo(
            type: skillType,
            currentQuantity: currentQuantity,
            quantityLabel: skillType.quantityLabel,
            quantityUnit: skillType.quantityUnit
        )
    }
    
    private static func getDefaultCategory(for sectionName: String?) -> String {
        guard let sectionName = sectionName?.lowercased() else { 
            return AppConstants.DefaultCategories.all 
        }
        
        return AppConstants.DefaultCategories.categoryMapping
            .first { sectionName.contains($0.key) }?.value 
            ?? AppConstants.DefaultCategories.all
    }
    
    init(skill: Skill) {
        self.skill = skill
        self._selectedCategory = State(initialValue: Self.getDefaultCategory(for: skill.sectionName))
    }
    
    private func loadSkills() {
        guard !isLoadingSkills else { return }
        isLoadingSkills = true
        skillLoadingError = nil
        
        OfficialSkillsData.shared.getSkillsForLevel(currentTeamLevel) { skills in
            DispatchQueue.main.async {
                self.isLoadingSkills = false
                self.availableSkills = skills
                self.skillLoadingError = nil
            }
        }
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                CurrentSkillInfoView(skill: skill, currentTeamLevel: currentTeamLevel)
                    .environmentObject(skillViewModel)
                
                SkillQuantitySectionView(
                    skill: skill,
                    skillType: skillTypeInfo.type,
                    currentQuantity: skillTypeInfo.currentQuantity,
                    attemptCount: $attemptCount,
                    showingQuantityEditor: $showingQuantityEditor
                )
                
                SkillSelectionView(
                    currentTeamLevel: currentTeamLevel,
                    categories: categories,
                    selectedCategory: $selectedCategory,
                    searchText: $searchText,
                    isSearchFieldFocused: _isSearchFieldFocused
                )
                
                if let error = skillLoadingError {
                    VStack(spacing: 16) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.system(size: 50))
                            .foregroundColor(.red)
                        
                        Text(NSLocalizedString("Failed to Load Skills", comment: "Error title for skill loading failure"))
                            .font(.headline)
                            .foregroundColor(.red)
                        
                        Text(error)
                            .font(.body)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                        
                        Button(NSLocalizedString("Retry", comment: "Button to retry loading skills")) {
                            skillLoadingError = nil
                            loadSkills()
                        }
                        .buttonStyle(PrimaryButtonStyle())
                    }
                    .padding()
                } else {
                    SkillsListView(
                        currentTeamLevel: currentTeamLevel,
                        filteredSkills: filteredSkills,
                        isLoadingSkills: isLoadingSkills,
                        selectedSkill: $selectedSkill
                    )
                }
            }
            .navigationTitle(NSLocalizedString("Edit Skill", comment: "Navigation title for editing skill"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(NSLocalizedString("Cancel", comment: "Cancel button")) {
                        dismiss()
                    }
                }
            }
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
                skillType: skillTypeInfo.type,
                currentQuantity: skillTypeInfo.currentQuantity,
                attemptCount: $attemptCount
            )
            .environmentObject(skillViewModel)
        }
        .onAppear {
            loadSkills()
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
