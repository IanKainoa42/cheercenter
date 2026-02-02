//
//  ScoresheetTab.swift
//  CheerCenter
//
//  Created by Gemini on 1/18/26.
//

import SwiftUI

struct ScoresheetTab: View {
    let team: Team
    @StateObject private var viewModel = ScoresheetViewModel()
    @Environment(\.colorScheme) var colorScheme
    @EnvironmentObject var workspaceViewModel: TeamWorkspaceViewModel

    var body: some View {
        Group {
            if viewModel.hasRoutine {
                contentView
            } else {
                emptyStateView
            }
        }
        .onAppear {
            viewModel.setTeam(team)
        }
        .onChange(of: team.objectID) { _ in
            viewModel.refreshData()
        }
    }

    // MARK: - Content View

    private var contentView: some View {
        ZStack(alignment: .bottomTrailing) {
            ScrollView {
                VStack(spacing: 16) {
                    // Summary Header
                    summaryHeader

                    // Category Cards
                    if viewModel.categories.isEmpty {
                        noSkillsView
                    } else {
                        ForEach(viewModel.categories) { category in
                            ScoresheetCategoryCard(categoryData: category)
                        }
                    }
                }
                .padding()
                // Add padding to avoid content being hidden by FAB
                .padding(.bottom, 80)
            }
            .background(Color(UIColor.systemGroupedBackground))
            .refreshable {
                viewModel.refreshData()
            }

            // Floating Action Button
            Button {
                workspaceViewModel.selectedTab = .routine
            } label: {
                Image(systemName: "pencil")
                    .font(.title2.bold())
                    .foregroundColor(.white)
                    .frame(width: 56, height: 56)
                    .background(Color.accentColor)
                    .clipShape(Circle())
                    .shadow(color: Color.black.opacity(0.2), radius: 4, x: 0, y: 4)
            }
            .padding()
            .accessibilityLabel("Edit Routine")
        }
    }

    // MARK: - Summary Header

    private var summaryHeader: some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Scoresheet")
                        .font(.title2.bold())

                    Text("Skills grouped by scoring category")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                // Total skills badge
                Text("\(totalSkillCount) skills")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(Color.accentColor))
            }

            // Category summary chips
            categoryChips
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(
                    colorScheme == .dark
                        ? Color(UIColor.secondarySystemBackground)
                        : Color.white
                )
                .shadow(color: Color.black.opacity(0.06), radius: 8, x: 0, y: 2)
        )
    }

    private var categoryChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(viewModel.allCategoriesWithCounts(), id: \.type) { item in
                    categoryChip(type: item.type, count: item.count)
                }
            }
        }
    }

    private func categoryChip(type: RoutineDifficultyCategoryType, count: Int) -> some View {
        HStack(spacing: 4) {
            Image(systemName: type.iconName)
                .font(.caption)
            Text("\(count)")
                .font(.caption.weight(.semibold))
        }
        .foregroundStyle(count > 0 ? type.accentColor : .secondary)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(
            Capsule()
                .fill(
                    count > 0
                        ? type.accentColor.opacity(0.12)
                        : Color.gray.opacity(0.1))
        )
    }

    private var totalSkillCount: Int {
        viewModel.categories.reduce(0) { $0 + $1.skillCount }
    }

    // MARK: - Empty States

    private var emptyStateView: some View {
        VStack(spacing: 20) {
            Image(systemName: "doc.text.magnifyingglass")
                .font(.system(size: 60))
                .foregroundStyle(.tertiary)

            VStack(spacing: 8) {
                Text("No Routine Yet")
                    .font(.title2.weight(.semibold))

                Text("Create a routine and add skills to see your scoresheet breakdown.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var noSkillsView: some View {
        VStack(spacing: 16) {
            Image(systemName: "sparkles")
                .font(.system(size: 40))
                .foregroundStyle(.tertiary)

            VStack(spacing: 8) {
                Text("No Skills Added")
                    .font(.headline)

                Text("Add skills to your routine to see them grouped by category.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(.vertical, 40)
    }
}

// MARK: - Preview

#Preview {
    let context = PersistenceController.shared.container.viewContext
    let team = Team(context: context)
    team.id = UUID()
    team.name = "Preview Team"
    team.createdDate = Date()

    // Minimal dependencies for preview
    let coreDataService = BaseCoreDataService(context: context)
    let athleteVM = AthleteViewModel(coreDataService: coreDataService)
    let stuntGroupVM = StuntGroupViewModel(coreDataService: coreDataService)
    let skillVM = SkillViewModel(coreDataService: coreDataService)
    let routineVM = RoutineViewModel(
        categoryService: SkillCategoryService.shared,
        routineCRUDService: RoutineCRUDService(context: context))
    let practiceTrackerVM = PracticeTrackerViewModel(coreDataService: coreDataService)
    let competitionVM = CompetitionViewModel(coreDataService: coreDataService)
    let stuntsTabVM = StuntsTabViewModel(
        team: team, routine: team.routine, viewContext: context, skillViewModel: skillVM,
        stuntGroupViewModel: stuntGroupVM)

    let workspaceVM = TeamWorkspaceViewModel(
        team: team,
        dependencies: TeamWorkspaceDependencies(
            athleteViewModel: athleteVM,
            stuntGroupViewModel: stuntGroupVM,
            skillViewModel: skillVM,
            routineViewModel: routineVM,
            practiceTrackerViewModel: practiceTrackerVM,
            stuntsTabViewModel: stuntsTabVM,
            competitionViewModel: competitionVM
        )
    )

    return NavigationStack {
        ScoresheetTab(team: team)
            .environmentObject(workspaceVM)
    }
}
