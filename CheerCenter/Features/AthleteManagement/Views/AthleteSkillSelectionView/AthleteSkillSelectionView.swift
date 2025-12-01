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

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Search Bar
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.secondary)
                    TextField("Search skills...", text: $searchText)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                    if !searchText.isEmpty {
                        Button(action: { searchText = "" }) {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(.secondary)
                        }
                    }
                }
                .padding()
                .background(Color(UIColor.systemBackground))

                // Filter Tabs
                Picker("Category", selection: $selectedTab) {
                    Text("All").tag(0)
                    Text("Standing").tag(1)
                    Text("Running").tag(2)
                    Text("Stunts").tag(3)
                }
                .pickerStyle(SegmentedPickerStyle())
                .padding(.horizontal)
                .padding(.bottom)

                // Skills List
                AthleteSkillSelectionSkillsList(
                    skills: filteredSkills,
                    isLoading: viewModel.isLoadingSkills,
                    selectedSkill: $viewModel.assignmentState.selectedSkill,
                    routineSkills: viewModel.routineSkills
                ) { skill in
                    if viewModel.assignmentState.selectedSkill?.id == skill.id {
                        viewModel.assignmentState.selectedSkill = nil
                    } else {
                        viewModel.assignmentState.selectedSkill = skill
                    }
                }
            }
            .navigationTitle("Select Skill")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Add Skill") {
                        if isStuntOrTossSkill {
                            createSkillAndShowStuntGroupAssignment()
                        } else {
                            viewModel.assignmentState.showingSaveConfirmation = true
                        }
                    }
                    .disabled(!canAssignSkill)
                }

                ToolbarItem(placement: .primaryAction) {
                    Button {
                        // Analytics action
                    } label: {
                        Image(systemName: "chart.bar")
                    }
                }
            }
            .onAppear {
                viewModel.loadData()
            }
            // Section Selection Alert
            .alert(
                "Select Section", isPresented: $viewModel.assignmentState.showingSaveConfirmation
            ) {
                ForEach(viewModel.availableSections, id: \.self) { section in
                    Button(section) {
                        viewModel.assignmentState.selectedSection = section
                        assignSkillToAthlete()
                    }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Choose which section of the routine this skill belongs to.")
            }
            // Stunt Group Assignment Sheet
            .sheet(isPresented: $viewModel.assignmentState.showingStuntGroupAssignment) {
                if let assignment = viewModel.assignmentState.initialStuntGroupAssignment,
                    let stuntGroupVM = appState.stuntGroupViewModel
                {
                    UnifiedStuntPositionView(
                        athletes: stuntGroupVM.athletes,
                        initialAssignment: assignment,
                        onSave: { newAssignment in
                            viewModel.assignmentState.initialStuntGroupAssignment = newAssignment
                            viewModel.assignmentState.showingStuntGroupAssignment = false
                        },
                        onCancel: {
                            viewModel.assignmentState.showingStuntGroupAssignment = false
                        }
                    )
                }

            }

            // Error Alert
            .alert(
                "Error",
                isPresented: Binding<Bool>(
                    get: { viewModel.assignmentState.errorMessage != nil },
                    set: { if !$0 { viewModel.assignmentState.errorMessage = nil } }
                )
            ) {
                Button("OK", role: .cancel) {}
            } message: {
                if let errorMessage = viewModel.assignmentState.errorMessage {
                    Text(errorMessage)
                }
            }
            .overlay {
                if viewModel.assignmentState.isAssigning {
                    ZStack {
                        Color.black.opacity(0.4)
                            .edgesIgnoringSafeArea(.all)
                        ProgressView("Assigning...")
                            .padding()
                            .background(Color(UIColor.systemBackground))
                            .cornerRadius(8)
                    }
                }
            }
        }
    }

    private var filteredSkills: [OfficialSkill] {
        var skills = viewModel.allSkills

        // Filter by search text
        if !searchText.isEmpty {
            skills = skills.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
        }

        // Filter by tab
        switch selectedTab {
        case 1:  // Standing
            skills = skills.filter { $0.category.contains("Standing") }
        case 2:  // Running
            skills = skills.filter { $0.category.contains("Running") }
        case 3:  // Stunts
            skills = skills.filter {
                OfficialSkillsData.shared.isStuntSkill($0.name)
                    || OfficialSkillsData.shared.isTossSkill($0.name)
            }
        default:
            break
        }

        return skills
    }

    private var canAssignSkill: Bool {
        viewModel.assignmentState.selectedSkill != nil
    }

    private var isStuntOrTossSkill: Bool {
        guard let skill = viewModel.assignmentState.selectedSkill else { return false }
        return OfficialSkillsData.shared.isStuntSkill(skill.name)
            || OfficialSkillsData.shared.isTossSkill(skill.name)
    }

    private func createSkillAndShowStuntGroupAssignment() {
        // For stunt/toss skills, we need to select a section first
        viewModel.assignmentState.showingSaveConfirmation = true
    }

    // This function is now called after section selection for ALL skills
    // But for stunt skills, it should trigger the sheet instead of direct assignment
    private func assignSkillToAthlete() {
        guard let skill = viewModel.assignmentState.selectedSkill else { return }

        if isStuntOrTossSkill {
            // Create the skill first
            if let createdSkill = viewModel.createSkill() {
                viewModel.assignmentState.createdSkillID = createdSkill.objectID
                viewModel.assignmentState.initialStuntGroupAssignment = StuntGroupAssignment(
                    flyer: viewModel.athlete,  // Access athlete from ViewModel
                    groupName: skill.name
                )
                // Ensure team is set on stuntGroupViewModel
                if let team = viewModel.athlete.team,  // Access athlete from ViewModel
                    let stuntGroupVM = appState.stuntGroupViewModel
                {
                    stuntGroupVM.setTeam(team)
                }
                viewModel.assignmentState.showingStuntGroupAssignment = true

                // Defer notification
                DispatchQueue.main.async {
                    NotificationCenter.default.post(
                        name: NSNotification.Name("AthleteDataChanged"), object: nil)
                }
            }
        } else {
            Task {
                viewModel.assignmentState.isAssigning = true
                viewModel.assignmentState.errorMessage = nil

                defer { viewModel.assignmentState.isAssigning = false }

                // Create the skill first
                guard viewModel.createSkill() != nil else {
                    viewModel.assignmentState.errorMessage =
                        "Failed to create skill. Please try again."
                    return
                }

                // Assign athlete to the skill
                await viewModel.assignAthleteToSkill(
                    skillName: skill.name, sectionName: viewModel.assignmentState.selectedSection)

                // Defer notification
                DispatchQueue.main.async {
                    NotificationCenter.default.post(
                        name: NSNotification.Name("AthleteDataChanged"), object: nil)
                }

                dismiss()
            }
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
