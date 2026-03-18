import SwiftUI

struct SkillReplacementView: View {
    let skill: Skill
    @EnvironmentObject var skillViewModel: SkillViewModel
    @StateObject private var pickerViewModel: OfficialSkillPickerViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var selectedSkill: OfficialSkill?

    @State private var skillLoadingError: String?
    @State private var showingDeleteConfirmation = false

    // MARK: - Computed Properties

    private var filteredSkills: [OfficialSkill] {
        pickerViewModel.filteredSkills
    }
    
    // Get skill names already in routine for prioritization
    private var routineSkillNames: Set<String> {
        guard let routine = skill.routine,
              let skills = routine.skills?.allObjects as? [Skill] else { return [] }
        return Set(skills.compactMap { $0.name })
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

    init(skill: Skill) {
        self.skill = skill
        let teamLevel = Int(skill.routine?.team?.level ?? 1)
        self._pickerViewModel = StateObject(
            wrappedValue: OfficialSkillPickerViewModel(teamLevel: teamLevel)
        )
    }

    private func loadSkills() async {
        guard !pickerViewModel.isLoading else { return }
        skillLoadingError = nil
        await pickerViewModel.loadSkills()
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

                // Filter UI
                SkillFilterView(filterOptions: $pickerViewModel.filterOptions)
                    .background(Color(.systemBackground))
                    .padding(.horizontal)
                
                Divider()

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
                            Task {
                                await loadSkills()
                            }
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
            NavigationStack {
                SkillReplacementConfirmationView(skill: officialSkill, currentSkill: skill) {
                    dismiss()
                }
                .environmentObject(skillViewModel)
            }
        }
        .alert("Delete Skill", isPresented: $showingDeleteConfirmation) {
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) {
                deleteSkill()
            }
        } message: {
            Text("Are you sure you want to delete this skill? This action cannot be undone.")
        }
        .task {
            await loadSkills()
            // Update routine skills for prioritization
            pickerViewModel.updateRoutineSkills(routineSkillNames)
        }
    }
}
