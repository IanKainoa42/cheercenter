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

    var body: some View {
        UnifiedSkillPickerView(
            mode: .onSelection { skill in
                viewModel.assignmentState.selectedSkill = skill
                viewModel.assignmentState.showingSaveConfirmation = true
            },
            teamLevel: viewModel.teamLevel,
            selectionMode: .single,
            routineSkillNames: viewModel.routineSkillNames
        )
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
            Button("Cancel", role: .cancel) {
                viewModel.assignmentState.selectedSkill = nil
            }
        } message: {
            Text("Choose which section of the routine this skill belongs to.")
        }
        // Stunt Group Assignment Sheet
        .sheet(isPresented: $viewModel.assignmentState.showingStuntGroupAssignment) {
            if let assignment = viewModel.assignmentState.initialStuntGroupAssignment,
                let stuntGroupVM = appState.stuntGroupViewModel {
                NavigationStack {
                    UnifiedStuntPositionView(
                        athletes: stuntGroupVM.athletes,
                        isUpdating: true,
                        initialAssignment: assignment,
                        onSave: { newAssignment in
                            viewModel.assignmentState.initialStuntGroupAssignment = newAssignment
                            viewModel.assignmentState.showingStuntGroupAssignment = false
                            dismiss() // Dismiss everything after saving stunt group
                        },
                        onCancel: {
                            viewModel.assignmentState.showingStuntGroupAssignment = false
                        }
                    )
                }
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
                    Color(uiColor: .systemBackground).opacity(0.7)
                        .edgesIgnoringSafeArea(.all)
                    LoadingStateView(message: "Assigning...")
                        .padding()
                        .background(AppConfiguration.Colors.background)
                        .cornerRadius(AppConfiguration.UI.smallCornerRadius)
                }
            }
        }
    }

    private var isStuntOrTossSkill: Bool {
        guard let skillName = viewModel.assignmentState.selectedSkill?.name else { return false }
        // Using OfficialSkillsData heuristics for OfficialSkill since derivedCategoryType logic uses Skill.
        return OfficialSkillsData.shared.isStuntSkillName(skillName)
            || OfficialSkillsData.shared.isTossSkillName(skillName)
    }

    private func assignSkillToAthlete() {
        guard let skill = viewModel.assignmentState.selectedSkill else { return }

        if isStuntOrTossSkill {
            // Create the skill first
            if let createdSkill = viewModel.createSkill() {
                _ = createdSkill  // Silence unused variable warning if necessary, or just use it
                viewModel.assignmentState.initialStuntGroupAssignment = StuntGroupAssignment(
                    flyer: viewModel.athlete,  // Access athlete from ViewModel
                    groupName: skill.name
                )
                // Ensure team is set on stuntGroupViewModel
                if let team = viewModel.athlete.team,
                    let stuntGroupVM = appState.stuntGroupViewModel {
                    stuntGroupVM.setTeam(team)
                }
                viewModel.assignmentState.showingStuntGroupAssignment = true

                // Defer notification
                Task { @MainActor in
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
                Task { @MainActor in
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
