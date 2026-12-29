// swiftlint:disable weak_self_async
// swiftlint:disable trailing_closure
// swiftlint:disable mainactor_context_access

import Combine
import CoreData
import Foundation
import SwiftUI

/// Dedicated Stunts tab for managing all stunt-related elements in one place
/// Includes stunt groups, stunt skills, and toss skills while keeping routine ordering aligned
struct StuntsTab: View {
    @ObservedObject var viewModel: StuntsTabViewModel
    let onShowRoutineTab: () -> Void

    @EnvironmentObject var stuntGroupViewModel: StuntGroupViewModel
    @EnvironmentObject var skillViewModel: SkillViewModel
    @Environment(\.managedObjectContext) private var viewContext

    private var team: Team { viewModel.team }
    private var routine: Routine? { viewModel.routine }

    init(viewModel: StuntsTabViewModel, onShowRoutineTab: @escaping () -> Void) {
        self._viewModel = ObservedObject(wrappedValue: viewModel)
        self.onShowRoutineTab = onShowRoutineTab
    }

    var body: some View {
        VStack(spacing: 0) {
            if routine != nil {
                RoutineIntegrationHeader(onShowRoutineTab: onShowRoutineTab)
            }
            StuntViewModePicker(selectedView: $viewModel.selectedView)

            Divider()

            StuntsTabContentView(
                viewModel: viewModel,
                routine: routine,
                onShowRoutineTab: onShowRoutineTab
            )
            .environmentObject(stuntGroupViewModel)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(backgroundGradient)
        .onAppear {
            if viewModel.routine != nil {
                viewModel.fetchData()
            }
        }
        .sheet(item: $viewModel.activeSheet) { activeSheet in
            StuntsTabSheetContent(
                activeSheet: activeSheet,
                viewModel: viewModel,
                stuntGroupViewModel: stuntGroupViewModel,
                skillViewModel: skillViewModel,
                team: team
            )
        }
        .alert("Error Loading Data", isPresented: .constant(viewModel.errorMessage != nil)) {
            Button("OK") {
                viewModel.errorMessage = nil
            }
        } message: {
            Text(viewModel.errorMessage ?? "An unknown error occurred. Please try again.")
        }
    }

    // MARK: - Background Gradient

    private var backgroundGradient: some View {
        LinearGradient(
            colors: [
                AppConfiguration.Colors.primary.opacity(0.06),
                AppConfiguration.Colors.secondaryBackground,
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .ignoresSafeArea()
    }
}

// MARK: - Extracted Subviews

private struct StuntViewModePicker: View {
    @Binding var selectedView: StuntViewMode

    var body: some View {
        Picker("View", selection: $selectedView) {
            Text("Sections").tag(StuntViewMode.sections)
            Text("Groups").tag(StuntViewMode.groups)
        }
        .pickerStyle(.segmented)
        .padding(.horizontal, AppConfiguration.UI.cardPadding)
        .padding(.vertical, AppConfiguration.UI.smallPadding)
        .accessibilityLabel("Stunt view mode selector")
        .accessibilityHint("Choose between sections or stunt groups")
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
                EmptyStateView(
                    systemImage: "exclamationmark.triangle",
                    title: "No Routine Created",
                    message: "Create a routine first to manage stunt skills and groups",
                    actionTitle: "Go to Routine Tab",
                    action: onShowRoutineTab
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                switch viewModel.selectedView {
                case .sections:
                    StuntSectionsListView(
                        sections: viewModel.sections,
                        stuntGroups: viewModel.stuntGroups,
                        teamSize: viewModel.team.effectiveAthleteCount,
                        onAddSection: { viewModel.activeSheet = .addSection },
                        onAddSkill: { sectionOrder in
                            viewModel.activeSheet = .addSkillForSection(sectionOrder: sectionOrder)
                        },
                        onAddGroup: { viewModel.activeSheet = .addStuntGroup }
                    )
                case .groups:
                    StuntGroupsListView(
                        stuntGroups: viewModel.stuntGroups,
                        routine: viewModel.routine,
                        team: viewModel.team,
                        onAddGroup: { viewModel.activeSheet = .addStuntGroup }
                    )
                }
            }
        }
        .refreshable {
            viewModel.fetchData()
            stuntGroupViewModel.forceRefresh()
        }
    }
}

private struct RoutineIntegrationHeader: View {
    let onShowRoutineTab: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: AppConfiguration.UI.listSpacing) {
            HStack {
                BrandSystemLabel(title: "Routine + Stunts", systemName: "link")
                    .font(.headline)
                    .foregroundStyle(BrandTheme.ColorToken.mute)
                Spacer()
            }

            Text("Build stunt skills in the Routine tab, then assign groups here.")
                .font(.subheadline)
                .foregroundColor(.secondary)

            Button(action: onShowRoutineTab) {
                BrandSystemLabel(title: "Edit Routine Stunts", systemName: "list.bullet.rectangle")
                    .font(.callout.weight(.semibold))
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(AppConfiguration.UI.cardPadding)
        .background(AppConfiguration.Colors.secondaryBackground)
        .cornerRadius(AppConfiguration.UI.mediumCornerRadius)
        .shadow(
            color: AppConfiguration.UI.Shadow.color,
            radius: AppConfiguration.UI.Shadow.radius,
            x: AppConfiguration.UI.Shadow.x,
            y: AppConfiguration.UI.Shadow.y
        )
        .padding(.horizontal, AppConfiguration.UI.cardPadding)
        .padding(.top, AppConfiguration.UI.smallPadding)
    }
}


private struct StuntsTabSheetContent: View {
    let activeSheet: StuntsTabViewModel.ActiveSheet
    @ObservedObject var viewModel: StuntsTabViewModel
    @ObservedObject var stuntGroupViewModel: StuntGroupViewModel
    @ObservedObject var skillViewModel: SkillViewModel
    let team: Team

    @Environment(\.managedObjectContext) private var viewContext

    var body: some View {
        Group {
            switch activeSheet {
            case .addStuntGroup:
                AddStuntGroupView(team: team, stuntGroupViewModel: stuntGroupViewModel)
                    .onDisappear {
                        viewModel.fetchData()
                        stuntGroupViewModel.forceRefresh()
                    }
            case .addSection:
                if let routine = viewModel.routine {
                    CreateSectionView(
                        routine: routine,
                        onComplete: { sectionName in
                            let skillService = SkillManagementService(context: viewContext)
                            _ = skillService.addSkill(
                                to: routine,
                                name: "New Skill",
                                difficulty: "Level Appropriate",
                                sectionName: sectionName,
                                sectionNumber: Int16((routine.skills?.count ?? 0) + 1),
                                categoryName: "Stunts"
                            )
                            viewModel.fetchData()
                        }
                    )
                    .onDisappear {
                        viewModel.fetchData()
                    }
                }
            case .addSkillForSection(let sectionOrder):
                if let routine = viewModel.routine {
                    UnifiedSkillPickerView(
                        routine: routine,
                        sectionName: "Section \(sectionOrder)",
                        sectionNumber: sectionOrder,
                        selectionMode: .single,
                        filterToStuntSkillsOnly: true
                    )
                    .environmentObject(stuntGroupViewModel)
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
}

// MARK: - Supporting Types

enum StuntViewMode: String {
    case sections
    case groups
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
