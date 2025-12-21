import SwiftUI

struct SkillReplacementView: View {
    let skill: Skill
    @EnvironmentObject var skillViewModel: SkillViewModel
    @StateObject private var pickerViewModel: OfficialSkillPickerViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var selectedCategory: String
    @State private var selectedSkill: OfficialSkill?
    @FocusState private var isSearchFieldFocused: Bool

    @State private var skillLoadingError: String?
    @State private var showingDeleteConfirmation = false

    // MARK: - Computed Properties

    private var categories: [String] {
        if pickerViewModel.allSkills.isEmpty {
            return AppConfiguration.Constants.DefaultCategories.categories
        }
        let allCategories = Set(pickerViewModel.allSkills.map { $0.category })
        return [AppConfiguration.Constants.DefaultCategories.all] + allCategories.sorted()
    }

    private var filteredSkills: [OfficialSkill] {
        pickerViewModel.allSkills.filter { skill in
            let categoryMatch =
                selectedCategory == AppConfiguration.Constants.DefaultCategories.all
                || skill.category == selectedCategory
            let searchMatch =
                pickerViewModel.searchText.isEmpty || skill.name.localizedCaseInsensitiveContains(pickerViewModel.searchText)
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
        guard let sectionName = sectionName else {
            return AppConfiguration.Constants.DefaultCategories.all
        }
        return SkillFilteringHelpers.getDefaultCategoryName(for: sectionName)
    }

    init(skill: Skill) {
        self.skill = skill
        self._selectedCategory = State(
            initialValue: Self.getDefaultCategory(for: skill.sectionName))
        let teamLevel = Int(skill.routine?.team?.level ?? 1)
        self._pickerViewModel = StateObject(
            wrappedValue: OfficialSkillPickerViewModel(teamLevel: teamLevel)
        )
    }

    private func loadSkills() {
        guard !pickerViewModel.isLoading else { return }
        skillLoadingError = nil

        Task {
            await pickerViewModel.loadSkills()
            // Error handling if needed
        }
    }

    private func deleteSkill() {
        skillViewModel.deleteSkill(
            skill, context: PersistenceController.shared.container.viewContext)
        dismiss()
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                CurrentSkillInfoView(skill: skill, currentTeamLevel: pickerViewModel.teamLevel)
                    .environmentObject(skillViewModel)

                SkillSelectionView(
                    currentTeamLevel: pickerViewModel.teamLevel,
                    categories: categories,
                    selectedCategory: $selectedCategory,
                    searchText: $pickerViewModel.searchText,
                    isSearchFieldFocused: _isSearchFieldFocused
                )

                if let error = skillLoadingError {
                    VStack(spacing: 16) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.system(size: 50))
                            .foregroundColor(.red)

                        Text(
                            NSLocalizedString(
                                "Failed to Load Skills",
                                comment: "Error title for skill loading failure")
                        )
                        .font(.headline)
                        .foregroundColor(.red)

                        Text(error)
                            .font(.body)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)

                        Button(
                            NSLocalizedString("Retry", comment: "Button to retry loading skills")
                        ) {
                            skillLoadingError = nil
                            loadSkills()
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    .padding()
                } else {
                    SkillsListView(
                        currentTeamLevel: pickerViewModel.teamLevel,
                        filteredSkills: filteredSkills,
                        isLoadingSkills: pickerViewModel.isLoading,
                        selectedSkill: $selectedSkill
                    )
                }
            }
            .navigationTitle(
                NSLocalizedString("Replace Skill", comment: "Navigation title for replacing skill")
            )
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(NSLocalizedString("Cancel", comment: "Cancel button")) {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(NSLocalizedString("Delete", comment: "Delete skill button")) {
                        showingDeleteConfirmation = true
                    }
                    .foregroundColor(.red)
                }
            }
        }
        .sheet(item: $selectedSkill) { officialSkill in
            SkillReplacementConfirmationView(skill: officialSkill, currentSkill: skill) {
                dismiss()
            }
            .environmentObject(skillViewModel)
        }
        .alert("Delete Skill", isPresented: $showingDeleteConfirmation) {
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) {
                deleteSkill()
            }
        } message: {
            Text("Are you sure you want to delete this skill? This action cannot be undone.")
        }
        .onAppear {
            loadSkills()
        }
    }
}
