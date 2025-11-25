//
//  AthleteSkillSelectionView.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import CoreData
import SwiftUI

struct AthleteSkillSelectionView: View {
    let athlete: Athlete
    @EnvironmentObject var appState: AppStateManager
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext

    @StateObject private var viewModel: AthleteSkillSelectionViewModel
    @State private var selectedSkill: OfficialSkill?
    @State private var selectedSection: String = ""
    @State private var searchText = ""
    @State private var selectedTab: Int = 0
    @State private var showingSaveConfirmation = false
    @State private var showingStuntGroupAssignment = false
    @State private var createdSkillID: NSManagedObjectID?  // Store ID instead of object
    @State private var isAssigning = false
    @State private var errorMessage: String?
    @State private var initialStuntGroupAssignment: StuntGroupAssignment?

    init(
        athlete: Athlete, viewContext: NSManagedObjectContext? = nil,
        appState: AppStateManager? = nil
    ) {
        self.athlete = athlete
        // Use provided context/appState or fall back to singletons
        // This allows for better testing while maintaining convenience
        let context = viewContext ?? PersistenceController.shared.container.viewContext
        let state = appState ?? AppStateManager()

        self._viewModel = StateObject(
            wrappedValue: AthleteSkillSelectionViewModel(
                athlete: athlete,
                viewContext: context,
                appState: state
            ))
    }

    private var mainCategories: [String] {
        SkillCategoryConstants.mainCategories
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
        return OfficialSkillsData.shared.isStuntSkill(skill.name)
            || OfficialSkillsData.shared.isTossSkill(skill.name)
    }

    private var teamAthletes: [Athlete] {
        guard let team = athlete.team,
            let roster = team.athletes as? Set<Athlete>
        else { return [] }
        return roster.sorted { ($0.name ?? "") < ($1.name ?? "") }
    }

    private var createdSkill: Skill? {
        guard let skillID = createdSkillID else { return nil }
        return viewContext.object(with: skillID) as? Skill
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
                        routineSkills: viewModel.routineSkills
                    ) { skill in
                        selectedSkill = skill
                    }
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
                VStack(spacing: 8) {
                    if let errorMessage = errorMessage {
                        Text(errorMessage)
                            .font(.caption)
                            .foregroundColor(.red)
                            .padding(.horizontal)
                    }

                    AthleteSkillSelectionActionBar(
                        canAssignSkill: canAssignSkill && !isAssigning,
                        isStuntOrTossSkill: isStuntOrTossSkill
                    ) {
                        showingSaveConfirmation = true
                    }
                }
            }
            .onAppear {
                viewModel.loadData()
            }
            .modifier(
                AthleteSkillSelectionAlerts(
                    showingSaveConfirmation: $showingSaveConfirmation,
                    showingStuntGroupAssignment: $showingStuntGroupAssignment,
                    selectedSkill: selectedSkill,
                    athlete: athlete,
                    createdSkill: createdSkill,
                    availableAthletes: teamAthletes,
                    initialStuntAssignment: initialStuntGroupAssignment,
                    onConfirmAssignment: {
                        if isStuntOrTossSkill {
                            createSkillAndShowStuntGroupAssignment()
                        } else {
                            assignSkillToAthlete()
                        }
                    },
                    onStuntGroupAssignment: { assignment in
                        handleStuntGroupAssignment(assignment)
                    },
                    onCancelStuntGroupAssignment: {
                        showingStuntGroupAssignment = false
                        initialStuntGroupAssignment = nil
                    },
                    onDismiss: {
                        // Handle any cleanup when the sheet is dismissed
                    }
                ))
        }
    }

    private func createSkillAndShowStuntGroupAssignment() {
        guard let skill = selectedSkill else { return }
        // Store the ID of the created skill
        if let skill = viewModel.createSkill(selectedSkill: skill, selectedSection: selectedSection)
        {
            createdSkillID = skill.objectID
            initialStuntGroupAssignment = StuntGroupAssignment(
                flyer: athlete,
                groupName: skill.name
            )
            // Ensure team is set on stuntGroupViewModel
            if let team = athlete.team,
                let stuntGroupVM = appState.stuntGroupViewModel
            {
                stuntGroupVM.setTeam(team)
            }
            showingStuntGroupAssignment = true
            // Defer notification to avoid state modification during view updates
            DispatchQueue.main.async {
                NotificationCenter.default.post(
                    name: NSNotification.Name("AthleteDataChanged"), object: nil)
            }
        }
    }

    private func handleStuntGroupAssignment(_ assignment: StuntGroupAssignment) {
        guard let skill = createdSkill,
            let team = athlete.team
        else { return }

        Task {
            do {
                guard let stuntGroupVM = appState.stuntGroupViewModel else {
                    throw NSError(
                        domain: "AthleteSkillSelection", code: 1,
                        userInfo: [NSLocalizedDescriptionKey: "StuntGroupViewModel not available"])
                }
                try await stuntGroupVM.createDynamicStuntGroup(
                    for: skill,
                    team: team,
                    flyer: assignment.flyer,
                    spotter: assignment.spotter,
                    mainBase: assignment.mainBase,
                    sideBase: assignment.sideBase,
                    frontSpot: assignment.frontSpot
                )
            } catch {
                AppLogger.error(
                    "Failed to update skill assignment: \(error.localizedDescription)",
                    category: .ui)
            }

            await MainActor.run {
                NotificationCenter.default.post(
                    name: NSNotification.Name("AthleteDataChanged"), object: nil)
                showingStuntGroupAssignment = false
                initialStuntGroupAssignment = nil  // Clear initial assignment
                createdSkillID = nil  // Clear created skill ID
            }
        }
    }

    private func cancelStuntGroupAssignment() {
        showingStuntGroupAssignment = false  // Dismiss sheet
        initialStuntGroupAssignment = nil

        if let skill = createdSkill {
            viewContext.delete(skill)
            do {
                try viewContext.save()
            } catch {
                AppLogger.error(
                    "Failed to delete temporary skill after cancelling stunt group assignment: \(error)",
                    category: .ui)
            }

            NotificationCenter.default.post(
                name: NSNotification.Name("AthleteDataChanged"), object: nil)
        }

        createdSkillID = nil  // Clear created skill ID
    }

    private func assignSkillToAthlete() {
        guard let skill = selectedSkill else { return }

        Task {
            isAssigning = true
            errorMessage = nil

            defer { isAssigning = false }

            // Create the skill first
            guard
                viewModel.createSkill(selectedSkill: skill, selectedSection: selectedSection) != nil
            else {
                errorMessage = "Failed to create skill. Please try again."
                return
            }

            // Assign athlete to the skill
            await viewModel.assignAthleteToSkill(
                skillName: skill.name, sectionName: selectedSection)

            // Defer notification to avoid state modification during view updates
            DispatchQueue.main.async {
                NotificationCenter.default.post(
                    name: NSNotification.Name("AthleteDataChanged"), object: nil)
            }

            dismiss()
        }
    }
}

// MARK: - Preview

#Preview {
    let context = PersistenceController.preview.container.viewContext
    let team = Team(context: context)
    team.name = "Preview Team"

    let athlete = Athlete(context: context)
    athlete.id = UUID()
    athlete.name = "John Doe"

    return NavigationStack {
        AthleteSkillSelectionView(athlete: athlete)
            .environment(\.managedObjectContext, context)
            .environmentObject(AppStateManager())
    }
}
