// swiftlint:disable weak_self_async
// swiftlint:disable trailing_closure
// swiftlint:disable mainactor_context_access

import Combine
import CoreData
import Foundation
import SwiftUI

/// Dedicated Stunts tab for managing all stunt-related elements in one place
/// Includes stunt groups, stunt skills, toss skills, and sequences
struct StuntsTab: View {
    @ObservedObject var viewModel: StuntsTabViewModel
    let onShowRoutineTab: () -> Void

    @EnvironmentObject var stuntGroupViewModel: StuntGroupViewModel
    @EnvironmentObject var skillViewModel: SkillViewModel
    @Environment(\.managedObjectContext)
    private var viewContext

    private var team: Team { viewModel.team }
    private var routine: Routine? { viewModel.routine }

    init(viewModel: StuntsTabViewModel, onShowRoutineTab: @escaping () -> Void) {
        self._viewModel = ObservedObject(wrappedValue: viewModel)
        self.onShowRoutineTab = onShowRoutineTab
    }

    var body: some View {
        VStack(spacing: 0) {
            StuntViewModePicker(selectedView: $viewModel.selectedView)

            Divider()

            StuntsTabContentView(
                viewModel: viewModel,
                routine: routine,
                onShowRoutineTab: onShowRoutineTab
            )
            .environmentObject(stuntGroupViewModel)
        }
        .edgesIgnoringSafeArea([])  // Respect all safe areas
        .onAppear {
            // Ensure data is loaded when view appears
            if viewModel.routine != nil {
                viewModel.fetchData()
            }
        }
        .sheet(item: $viewModel.activeSheet) { sheetType in
            Group {
                switch sheetType {
                case .addStuntGroup:
                    AddStuntGroupView(team: team, stuntGroupViewModel: stuntGroupViewModel)
                        .onDisappear {
                            // Refresh data when sheet dismisses
                            viewModel.fetchData()
                            stuntGroupViewModel.forceRefresh()
                        }
                case .addStuntSkill:
                    if let routine = viewModel.routine {
                        AddSkillView(
                            routine: routine,
                            sectionName: "Stunts",
                            sectionNumber: Int16((routine.skills?.count ?? 0) + 1),
                            filterToStuntSkillsOnly: true
                        )
                        .onDisappear {
                            // Refresh data when sheet dismisses
                            viewModel.fetchData()
                        }
                    }
                case .addSection:
                    if let routine = viewModel.routine {
                        CreateSectionView(
                            routine: routine,
                            onComplete: { sectionName in
                                // Automatically create a placeholder skill to establish the new section
                                let skillService = SkillManagementService(context: viewContext)
                                _ = skillService.addSkill(
                                    to: routine,
                                    name: "New Skill",
                                    difficulty: "Level Appropriate",
                                    sectionName: sectionName,
                                    sectionNumber: Int16((routine.skills?.count ?? 0) + 1),
                                    categoryName: "Stunts"
                                )
                                // Refresh data after creating section
                                viewModel.fetchData()
                            }
                        )
                        .onDisappear {
                            viewModel.fetchData()
                        }
                    }
                case .addSequence:
                    if let routine = viewModel.routine {
                        AddSequenceView(routine: routine) { sequenceName, sectionName in
                            // Create a Skill flagged as a sequence within the specified section

                            // Get existing skills in this section to determine sectionOrder
                            let existingSkills = (routine.skills?.allObjects as? [Skill] ?? [])
                                .filter {
                                    $0.sectionName == sectionName && $0.isSequence == false
                                        && $0.parentSequence == nil
                                }
                            let nextOrder = Int16(
                                (existingSkills.map { $0.sectionOrder }.max() ?? 0) + 1)

                            // Create the sequence as a Skill with isSequence = true
                            let sequence = Skill(context: viewContext)
                            sequence.id = UUID()
                            sequence.name = sequenceName
                            sequence.sectionName = sectionName
                            sequence.sectionOrder = nextOrder
                            sequence.isSequence = true
                            sequence.routine = routine

                            // Link to section if Section entity exists
                            if let sections = routine.sections?.allObjects as? [Section] {
                                if let section = sections.first(where: { $0.name == sectionName }) {
                                    sequence.section = section
                                }
                            }

                            do {
                                try viewContext.save()
                                // Refresh data immediately after creating sequence
                                Task { @MainActor in
                                    viewModel.fetchData()
                                }
                            } catch {
                                AppLogger.coreData(
                                    "Error saving sequence: \(error.localizedDescription)",
                                    level: .error)
                            }
                        }
                        .onDisappear {
                            // Also refresh when sheet dismisses to catch any changes
                            Task { @MainActor in
                                viewModel.fetchData()
                            }
                        }
                    }
                case .addSkillForSection(let sectionName):
                    if let routine = viewModel.routine {
                        AddSkillView(
                            routine: routine,
                            sectionName: sectionName,
                            sectionNumber: Int16((routine.skills?.count ?? 0) + 1),
                            filterToStuntSkillsOnly: true
                        )
                        .onDisappear {
                            // Refresh data when sheet dismisses
                            viewModel.fetchData()
                        }
                    }
                case .addSkillToSequence(let sequence):
                    if let routine = viewModel.routine, let sectionName = sequence.sectionName {
                        // Create a custom view or modify AddSkillView to handle sequence children
                        AddSkillToSequenceView(
                            routine: routine,
                            sequence: sequence,
                            sectionName: sectionName,
                            skillViewModel: skillViewModel
                        )
                        .onDisappear {
                            viewModel.fetchData()
                        }
                    }
                case .manageSkillAssignments(let skill):
                    SkillAssignmentView(
                        skill: skill,
                        forceStuntGroupAssignment: skillViewModel.isStuntOrTossSkill(skill)
                    )
                    .environmentObject(skillViewModel)
                    .environmentObject(stuntGroupViewModel)
                    .onDisappear {
                        viewModel.fetchData()
                    }
                }
            }
        }
        .alert("Error Loading Data", isPresented: .constant(viewModel.errorMessage != nil)) {
            Button("OK") {
                viewModel.errorMessage = nil  // Clear the error
            }
        } message: {
            Text(viewModel.errorMessage ?? "An unknown error occurred. Please try again.")
        }
    }

    @MainActor
    static func refreshStuntsData(viewModel: StuntsTabViewModel) async {
        viewModel.fetchData()
    }

    // MARK: - Static Subviews

    static func noRoutineView(onShowRoutineTab: @escaping () -> Void) -> some View {
        VStack(spacing: 24) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 64))
                .foregroundColor(.orange)

            Text("No Routine Created")
                .font(.title2)
                .fontWeight(.semibold)

            Text("Create a routine first to manage stunt skills and groups")
                .font(.body)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)

            Button("Go to Routine Tab") {
                onShowRoutineTab()
            }
            .buttonStyle(.borderedProminent)
            .accessibilityLabel("Go to Routine Tab")
            .accessibilityHint("Navigate to the routine tab to create a routine")
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    static func stuntGroupsView(viewModel: StuntsTabViewModel) -> some View {
        StuntGroupsListView(
            stuntGroups: viewModel.stuntGroups,
            routine: viewModel.routine,
            team: viewModel.team,
            onAddGroup: { viewModel.activeSheet = StuntsTabViewModel.SheetType.addStuntGroup }
        )
    }

    static func stuntSkillsView(viewModel: StuntsTabViewModel) -> some View {
        SkillListView(
            skills: viewModel.stuntSkills,
            onAddSkill: { viewModel.activeSheet = StuntsTabViewModel.SheetType.addStuntSkill },
            onManageAssignments: { skill in
                viewModel.activeSheet = StuntsTabViewModel.SheetType.manageSkillAssignments(skill)
            },
            emptyStateTitle: "No Stunt Skills",
            emptyStateMessage: "Add stunt skills to your routine from the Routine tab",
            emptyStateImage: "star.fill",
            emptyStateActionTitle: "Add Stunt Skill",
            onRefresh: {
                await refreshStuntsData(viewModel: viewModel)
            }
        )
    }

    static func tossSkillsView(viewModel: StuntsTabViewModel) -> some View {
        SkillListView(
            skills: viewModel.tossSkills,
            onAddSkill: { viewModel.activeSheet = StuntsTabViewModel.SheetType.addStuntSkill },
            onManageAssignments: { skill in
                viewModel.activeSheet = StuntsTabViewModel.SheetType.manageSkillAssignments(skill)
            },
            emptyStateTitle: "No Toss Skills",
            emptyStateMessage: "Add toss skills to your routine from the Routine tab",
            emptyStateImage: "figure.fall",
            emptyStateActionTitle: "Add Toss Skill",
            onRefresh: {
                await refreshStuntsData(viewModel: viewModel)
            }
        )
    }

    static func stuntSequencesView(viewModel: StuntsTabViewModel) -> some View {
        StuntSequencesListView(
            sequences: viewModel.sequences,
            stuntGroups: viewModel.stuntGroups,
            onAddSection: { viewModel.activeSheet = StuntsTabViewModel.SheetType.addSequence },
            onAddSkill: { sequence in
                viewModel.activeSheet = StuntsTabViewModel.SheetType.addSkillToSequence(sequence)
            },
            onMoveSkill: { source, destination, sequence in
                Task { await viewModel.moveSkill(from: source, to: destination, in: sequence) }
            },
            onDeleteSkill: { indexSet, sequence in
                Task { await viewModel.deleteSkill(at: indexSet, from: sequence) }
            },
            onDeleteSequence: { sequence in
                Task { await viewModel.deleteSequence(sequence) }
            },
            onToggleStuntAssignment: { skill, group in
                Task { await viewModel.toggleGroupAssignment(for: group, skill: skill) }
            },
            onAddGroup: { viewModel.activeSheet = StuntsTabViewModel.SheetType.addStuntGroup }
        )
    }

    static func stuntSectionsView(viewModel: StuntsTabViewModel) -> some View {
        StuntSectionsListView(
            sections: viewModel.sections,
            stuntGroups: viewModel.stuntGroups,
            onAddSection: { viewModel.activeSheet = StuntsTabViewModel.SheetType.addSection },
            onAddSkill: { sectionName in
                viewModel.activeSheet = StuntsTabViewModel.SheetType.addSkillForSection(sectionName)
            },
            onAddGroup: { viewModel.activeSheet = StuntsTabViewModel.SheetType.addStuntGroup }
        )
    }
}

// MARK: - Extracted Subviews

private struct StuntViewModePicker: View {
    @Binding var selectedView: StuntViewMode

    var body: some View {
        Picker("View", selection: $selectedView) {
            Text("Sequences").tag(StuntViewMode.sequences)
            Text("Sections").tag(StuntViewMode.sections)
            Text("Groups").tag(StuntViewMode.groups)
            Text("Stunt Skills").tag(StuntViewMode.stuntSkills)
            Text("Toss Skills").tag(StuntViewMode.tossSkills)
        }
        .pickerStyle(.segmented)
        .padding()
        .accessibilityLabel("Stunt view mode selector")
        .accessibilityHint("Choose between viewing stunt groups, stunt skills, or toss skills")
    }
}

private struct StuntsTabContentView: View {
    @ObservedObject var viewModel: StuntsTabViewModel
    let routine: Routine?
    let onShowRoutineTab: () -> Void
    @EnvironmentObject var stuntGroupViewModel: StuntGroupViewModel

    var body: some View {
        Group {
            if routine == nil {
                StuntsTab.noRoutineView(onShowRoutineTab: onShowRoutineTab)
            } else {
                switch viewModel.selectedView {
                case .sequences:
                    StuntsTab.stuntSequencesView(viewModel: viewModel)
                case .sections:
                    StuntsTab.stuntSectionsView(viewModel: viewModel)
                case .groups:
                    StuntsTab.stuntGroupsView(viewModel: viewModel)
                case .stuntSkills:
                    StuntsTab.stuntSkillsView(viewModel: viewModel)
                case .tossSkills:
                    StuntsTab.tossSkillsView(viewModel: viewModel)
                }
            }
        }
        .refreshable {
            await refreshStuntsData()
        }
    }

    @MainActor
    private func refreshStuntsData() async {
        viewModel.fetchData()
        stuntGroupViewModel.forceRefresh()
    }
}

// MARK: - Supporting Types

enum StuntViewMode: String {
    case sequences
    case sections
    case groups
    case stuntSkills
    case tossSkills
}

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

            // Create some sample skills
            for i in 1...5 {
                let skill = Skill(context: context)
                skill.id = UUID()
                skill.name = "Skill \(i)"
                skill.difficulty = "Level 1"
                skill.sectionName = "Stunts"
                skill.sectionOrder = Int16(i)
                skill.routine = routine
            }

            // Create stunt groups
            let group1 = StuntGroup(context: context)
            group1.id = UUID()
            group1.name = "Group 1"
            group1.team = team
            group1.createdDate = Date()

            let group2 = StuntGroup(context: context)
            group2.id = UUID()
            group2.name = "Group 2"
            group2.team = team
            group2.createdDate = Date()

            _ = try? context.save()

            let coreDataService = BaseCoreDataService(context: context)
            let skillViewModel = SkillViewModel(coreDataService: coreDataService)
            let stuntGroupViewModel = StuntGroupViewModel(coreDataService: coreDataService)
            let stuntsTabViewModel = StuntsTabViewModel(
                team: team,
                routine: routine,
                viewContext: context,
                skillViewModel: skillViewModel,
                stuntGroupViewModel: stuntGroupViewModel
            )

            return StuntsTab(
                viewModel: stuntsTabViewModel
            ) {
                // onShowRoutineTab
            }
            .environment(\.managedObjectContext, context)
            .environmentObject(stuntGroupViewModel)
            .environmentObject(skillViewModel)
        }
        return makePreview()
    }
#endif

// swiftlint:enable weak_self_async
// swiftlint:enable trailing_closure
// swiftlint:enable mainactor_context_access
