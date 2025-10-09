//
//  AthleteSkillSelectionView.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import SwiftUI
import CoreData

struct AthleteSkillSelectionView: View {
    let athlete: Athlete
    @EnvironmentObject var appState: AppStateManager
    @EnvironmentObject var athleteViewModel: AthleteViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    
    @StateObject private var viewModel: AthleteSkillSelectionViewModel
    @State private var selectedSkill: OfficialSkill?
    @State private var selectedSection: String = ""
    @State private var searchText = ""
    @State private var selectedTab: Int = 0
    @State private var showingSaveConfirmation = false
    @State private var showingStuntGroupAssignment = false
    @State private var createdSkill: Skill?
    
    init(athlete: Athlete) {
        self.athlete = athlete
        self._viewModel = StateObject(wrappedValue: AthleteSkillSelectionViewModel(
            athlete: athlete,
            viewContext: PersistenceController.shared.container.viewContext,
            appState: AppStateManager.shared
        ))
    }
    
    private var mainCategories: [String] {
        ["All", "Stunts", "Tosses", "Standing Tumbling", "Running Tumbling", "Jumps", "Pyramid"]
    }
    
    private var filteredSkills: [OfficialSkill] {
        var filtered = viewModel.allSkills
        
        if !searchText.isEmpty {
            filtered = filtered.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
        }
        
        // Separate routine skills from other skills
        let routineSkillNames = Set(viewModel.routineSkills.map { $0.name })
        let routineSkillsInFiltered = filtered.filter { routineSkillNames.contains($0.name) }
        let otherSkillsInFiltered = filtered.filter { !routineSkillNames.contains($0.name) }
        
        return routineSkillsInFiltered + otherSkillsInFiltered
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
    
    private var canAssignSkill: Bool {
        selectedSkill != nil && !selectedSection.isEmpty
    }
    
    private var isStuntOrTossSkill: Bool {
        guard let skill = selectedSkill else { return false }
        return OfficialSkillsData.shared.isStuntSkill(skill.name) || OfficialSkillsData.shared.isTossSkill(skill.name)
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Header
                AthleteSkillSelectionHeader(
                    athlete: athlete,
                    selectedSection: $selectedSection,
                    searchText: $searchText,
                    availableSections: viewModel.availableSections,
                    teamLevel: viewModel.teamLevel
                )
                
                Divider()
                
                // Skills List with Tabs
                VStack(spacing: 0) {
                    // Category Tabs
                    AthleteSkillSelectionCategoryTabs(
                        selectedTab: $selectedTab,
                        mainCategories: mainCategories
                    )
                    
                    // Skills List for Selected Tab
                    AthleteSkillSelectionSkillsList(
                        skills: skillsForSelectedTab,
                        isLoading: viewModel.isLoadingSkills,
                        selectedSkill: $selectedSkill,
                        routineSkills: viewModel.routineSkills,
                        onSkillTap: { skill in
                            selectedSkill = skill
                        }
                    )
                }
            }
            .navigationTitle("Add Skill")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
            .safeAreaInset(edge: .bottom) {
                AthleteSkillSelectionActionBar(
                    canAssignSkill: canAssignSkill,
                    isStuntOrTossSkill: isStuntOrTossSkill,
                    onAssign: {
                        showingSaveConfirmation = true
                    }
                )
            }
            .onAppear {
                viewModel.loadData()
            }
            .modifier(AthleteSkillSelectionAlerts(
                showingSaveConfirmation: $showingSaveConfirmation,
                showingStuntGroupAssignment: $showingStuntGroupAssignment,
                selectedSkill: selectedSkill,
                athlete: athlete,
                createdSkill: createdSkill,
                onConfirmAssignment: {
                    if isStuntOrTossSkill {
                        createSkillAndShowStuntGroupAssignment()
                    } else {
                        assignSkillToAthlete()
                    }
                },
                onDismiss: {
                    dismiss()
                }
            ))
        }
    }
    
    private func createSkillAndShowStuntGroupAssignment() {
        guard let skill = selectedSkill else { return }
        
        if let skill = viewModel.createSkill(selectedSkill: skill, selectedSection: selectedSection) {
            createdSkill = skill
            showingStuntGroupAssignment = true
        }
    }
    
    private func assignSkillToAthlete() {
        guard let skill = selectedSkill else { return }
        
        _ = viewModel.createSkill(selectedSkill: skill, selectedSection: selectedSection)
        
        Task {
            await viewModel.assignAthleteToSkill(skillName: skill.name, sectionName: selectedSection)
        }
        
        dismiss()
    }
}

// MARK: - Preview

#Preview {
    let context = PersistenceController.preview.container.viewContext
    let athlete = Athlete(context: context)
    athlete.id = UUID()
    athlete.name = "John Doe"

    return NavigationStack {
        AthleteSkillSelectionView(athlete: athlete)
            .environment(\.managedObjectContext, context)
            .environmentObject(AppStateManager.shared)
            .environmentObject(AthleteViewModel())
    }
}
