import CoreData
import Foundation
import SwiftUI

/// View for adding a skill to a sequence (as a child of the sequence)
struct AddSkillToSequenceView: View {
    let routine: Routine
    let sequence: Skill  // The parent sequence
    let sectionName: String
    @ObservedObject var skillViewModel: SkillViewModel
    @StateObject private var pickerViewModel: OfficialSkillPickerViewModel

    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    @State private var selectedCategory: SkillCategory?
    @State private var selectedSkill: OfficialSkill?
    @State private var isShowingConfirmation = false
    @State private var availableCategories: [SkillCategory] = []
    @State private var buttonRefreshID = UUID()
    @State private var selectedTab: Int = 0

    init(routine: Routine, sequence: Skill, sectionName: String, skillViewModel: SkillViewModel) {
        self.routine = routine
        self.sequence = sequence
        self.sectionName = sectionName
        self.skillViewModel = skillViewModel
        self._pickerViewModel = StateObject(
            wrappedValue: OfficialSkillPickerViewModel(teamLevel: Int(routine.team?.level ?? 1))
        )
    }

    private var isButtonEnabled: Bool {
        selectedSkill != nil
    }

    private var buttonBackgroundColor: Color {
        selectedSkill == nil ? Color.gray.opacity(0.6) : AppConfiguration.Colors.primary
    }

    private var mainCategories: [String] {
        SkillCategoryConstants.mainCategories
    }

    private var skillsForSelectedTab: [OfficialSkill] {
        let categoryName = mainCategories[selectedTab]

        if categoryName == "All" {
            return filteredSkills
        }

        return filteredSkills.filter { skill in
            switch categoryName {
            case "Stunts":
                return skill.category.hasPrefix("Stunts")
            case "Tosses":
                return skill.category == "Tosses"
            case "Standing Tumbling":
                return skill.category == "Standing Tumbling"
            case "Running Tumbling":
                return skill.category == "Running Tumbling"
            case "Jumps":
                return skill.category == "Jumps"
            case "Pyramid":
                return skill.category == "Pyramid"
            default:
                return true
            }
        }
    }

    private var filteredSkills: [OfficialSkill] {
        var filtered = pickerViewModel.allSkills

        // Filter to stunt/toss skills only
        filtered = filtered.filter { skill in
            skill.category.hasPrefix("Stunts") || skill.category == "Tosses"
        }

        if let selectedCategory = selectedCategory,
            let categoryName = selectedCategory.name {
            filtered = filtered.filter { skill in
                switch categoryName {
                case "Stunt":
                    return skill.category.hasPrefix("Stunts")
                case "Toss":
                    return skill.category == "Tosses"
                default:
                    return true
                }
            }
        }

        if !pickerViewModel.searchText.isEmpty {
            filtered = filtered.filter {
                $0.name.localizedCaseInsensitiveContains(pickerViewModel.searchText)
            }
        }

        return filtered
    }

    private func loadCategories() {
        availableCategories = SkillCategoryService.shared.getAllCategories()
        if selectedCategory == nil {
            selectedCategory = availableCategories.first {
                $0.name == "Stunt"
            }
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Header
                AddSkillHeaderView(
                    sequence: sequence,
                    selectedSkill: selectedSkill,
                    selectedCategory: $selectedCategory,
                    availableCategories: availableCategories,
                    searchText: $pickerViewModel.searchText
                )

                Divider()

                // Skills List with Tabs
                if pickerViewModel.isLoading {
                    VStack(spacing: 16) {
                        ProgressView()
                            .scaleEffect(1.5)
                        Text("Loading skills...")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    // Skills List for Selected Tab with Sticky Tabs
                    SkillSelectionListView(
                        skills: skillsForSelectedTab,
                        selectedSkill: $selectedSkill,
                        buttonRefreshID: $buttonRefreshID
                    )
                    .safeAreaInset(edge: .top, spacing: 0) {
                        SkillCategoryTabsView(
                            categories: mainCategories,
                            selectedTab: $selectedTab
                        )
                    }
                }
            }
            .navigationTitle("Add Skill")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
            .safeAreaInset(edge: .bottom) {
                Button(action: {
                    isShowingConfirmation = true
                }) {
                    HStack {
                        Image(systemName: "checkmark.circle.fill")
                        Text("Confirm Selection")
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(buttonBackgroundColor)
                    .foregroundColor(.white)
                    .cornerRadius(AppConfiguration.UI.mediumCornerRadius)
                }
                .disabled(!isButtonEnabled)
                .id(buttonRefreshID)
                .padding(.horizontal)
                .padding(.bottom, 8)
                .background(Color(.systemBackground))
            }
            .onAppear {
                loadCategories()
            }
            .task {
                await pickerViewModel.loadSkills()
            }
            .sheet(isPresented: $isShowingConfirmation) {
                if let skill = selectedSkill {
                    SkillConfirmationForSequenceView(
                        skill: skill,
                        routine: routine,
                        sequence: sequence,
                        sectionName: sectionName,
                        selectedCategory: selectedCategory
                    ) {
                        isShowingConfirmation = false
                        dismiss()
                    }
                    .environmentObject(skillViewModel)
                }
            }
            .interactiveDismissDisabled(selectedSkill != nil)
        }
    }
}

// MARK: - Preview

#if DEBUG
    #Preview {
        @MainActor
        func makePreview() -> some View {
            let controller = PersistenceController(inMemory: true)
            let context = controller.container.viewContext

            let team = Team(context: context)
            team.id = UUID()
            team.name = "Preview Team"
            team.level = 1
            team.createdDate = Date()

            let routine = Routine(context: context)
            routine.id = UUID()
            routine.createdDate = Date()
            routine.team = team

            let sequence = Skill(context: context)
            sequence.id = UUID()
            sequence.name = "Elite Sequence"
            sequence.isSequence = true
            sequence.sectionName = "Stunts"
            sequence.sectionOrder = 1
            sequence.routine = routine

            _ = try? context.save()

            let skillViewModel = SkillViewModel(
                coreDataService: BaseCoreDataService(context: context))

            return AddSkillToSequenceView(
                routine: routine,
                sequence: sequence,
                sectionName: "Stunts",
                skillViewModel: skillViewModel
            )
            .environment(\.managedObjectContext, context)
        }
        return makePreview()
    }
#endif
