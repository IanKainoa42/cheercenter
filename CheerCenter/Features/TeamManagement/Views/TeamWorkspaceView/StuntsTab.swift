import CoreData
import Foundation
import SwiftUI
import Combine


/// Dedicated Stunts tab for managing all stunt-related elements in one place
/// Includes stunt groups, stunt skills, toss skills, and sequences
struct StuntsTab: View {
    private let team: Team
    private let routine: Routine?
    let onSwitchTeam: () -> Void

    @StateObject private var viewModel: StuntsTabViewModel
    @EnvironmentObject var stuntGroupViewModel: StuntGroupViewModel
    @EnvironmentObject var skillViewModel: SkillViewModel
    @Environment(\.managedObjectContext) private var viewContext

    init(
        team: Team,
        routine: Routine?,
        onSwitchTeam: @escaping () -> Void,
        viewContext: NSManagedObjectContext,
        skillViewModel: SkillViewModel,
        stuntGroupViewModel: StuntGroupViewModel
    ) {
        self.team = team
        self.routine = routine
        self.onSwitchTeam = onSwitchTeam
        
        // Initialize the view model with required dependencies
        self._viewModel = StateObject(wrappedValue: StuntsTabViewModel(
            team: team,
            routine: routine,
            viewContext: viewContext,
            skillViewModel: skillViewModel,
            stuntGroupViewModel: stuntGroupViewModel
        ))
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // View mode picker
                Picker("View", selection: $viewModel.selectedView) {
                    Text("Sections").tag(StuntViewMode.sections)
                    Text("Groups").tag(StuntViewMode.groups)
                    Text("Stunt Skills").tag(StuntViewMode.stuntSkills)
                    Text("Toss Skills").tag(StuntViewMode.tossSkills)
                }
                .pickerStyle(.segmented)
                .padding()
                .accessibilityLabel("Stunt view mode selector")
                .accessibilityHint("Choose between viewing stunt groups, stunt skills, or toss skills")
                
                Divider()
                
                // Content based on selected view
                if routine == nil {
                    noRoutineView
                } else {
                    switch viewModel.selectedView {
                    case .sections:
                        stuntSectionsView
                    case .groups:
                        stuntGroupsView
                    case .stuntSkills:
                        stuntSkillsView
                    case .tossSkills:
                        tossSkillsView
                    }
                }
            }
            .navigationTitle("Stunts & Groups")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                // Toolbar items are defined in the extension below
                toolbarContent
            }
            .sheet(isPresented: $viewModel.showingAddStuntGroup) {
                AddStuntGroupView(team: team, stuntGroupViewModel: stuntGroupViewModel)
                    .environmentObject(stuntGroupViewModel)
            }
            .sheet(isPresented: $viewModel.showingAddStuntSkill) {
                Group {
                    if let routine {
                        AddSkillView(
                            routine: routine,
                            sectionName: "Stunts",
                            sectionNumber: Int16((routine.skills?.count ?? 0) + 1) // This could also move to VM
                        )
                        .environmentObject(skillViewModel)
                    } else {
                        EmptyView()
                    }
                }
            }
            .sheet(isPresented: $viewModel.showingAddSection) {
                CreateSectionView(
                    routine: routine,
                    onComplete: { sectionName in
                        viewModel.showingAddSection = false
                        viewModel.showingAddSkillForSection = sectionName
                    }
                )
            }
            .sheet(isPresented: Binding(
                get: { viewModel.showingAddSkillForSection != nil },
                set: { if !$0 { viewModel.showingAddSkillForSection = nil } }
            )) {
                Group {
                    if let routine, let sectionName = viewModel.showingAddSkillForSection {
                        AddSkillView(
                            routine: routine,
                            sectionName: sectionName,
                            sectionNumber: Int16((routine.skills?.count ?? 0) + 1)
                        )
                        .environmentObject(skillViewModel)
                    } else {
                        EmptyView()
                    }
                }
            }
            .fixNavigationBarConstraints()
        }
    }
    
    // MARK: - Toolbar
    
    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .navigationBarTrailing) {
            Menu {
                Button(action: { viewModel.showingAddStuntGroup = true }) {
                    Label("Add Stunt Group", systemImage: "person.3.fill")
                }
                .accessibilityLabel("Add Stunt Group")
                .accessibilityHint("Create a new stunt group for this team")
                
                if routine != nil {
                    Button(action: { viewModel.showingAddStuntSkill = true }) {
                        Label("Add Stunt Skill", systemImage: "star.fill")
                    }
                    .accessibilityLabel("Add Stunt Skill")
                    .accessibilityHint("Add a new stunt or toss skill to the routine")
                    
                    Divider()
                    
                    Button(action: {
                        Task {
                            await assignAllStuntGroups()
                        }
                    }) {
                        Label("Auto-Assign All Groups", systemImage: "wand.and.stars")
                    }
                    .accessibilityLabel("Auto-Assign All Groups")
                    .accessibilityHint("Automatically assign stunt groups to all skills in the routine")
                }
            } label: {
                Image(systemName: "plus.circle.fill")
                    .font(.title3)
            }
        }
    }
    
    // MARK: - View Content
    
    private var noRoutineView: some View {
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
                onSwitchTeam()
            }
            .buttonStyle(.borderedProminent)
            .accessibilityLabel("Go to Routine Tab")
            .accessibilityHint("Navigate to the routine tab to create a routine")
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    private var stuntGroupsView: some View {
        StuntGroupsListView(
            stuntGroups: viewModel.stuntGroups,
            routine: routine,
            team: team,
            onAddGroup: { viewModel.showingAddStuntGroup = true }
        )
    }
    
    private var stuntSkillsView: some View {
        ScrollView {
            LazyVStack(spacing: 12) {
                if viewModel.stuntSkills.isEmpty {
                    EmptyStateView(
                        systemImage: "star.fill",
                        title: "No Stunt Skills",
                        message: "Add stunt skills to your routine from the Routine tab",
                        actionTitle: "Add Stunt Skill"
                    ) {
                        viewModel.showingAddStuntSkill = true
                    }
                    .padding(.top, 40)
                } else {
                    ForEach(viewModel.stuntSkills, id: \.objectID) { skill in
                        StuntSkillCard(skill: skill)
                            .environmentObject(skillViewModel)
                            .environmentObject(stuntGroupViewModel)
                    }
                }
            }
            .padding()
        }
        StuntSkillsListView(
            skills: viewModel.stuntSkills,
            onAddSkill: { viewModel.showingAddStuntSkill = true }
        )
    }
    
    private var tossSkillsView: some View {
        ScrollView {
            LazyVStack(spacing: 12) {
                if viewModel.tossSkills.isEmpty {
                    EmptyStateView(
                        systemImage: "figure.fall",
                        title: "No Toss Skills",
                        message: "Add toss skills to your routine from the Routine tab",
                        actionTitle: "Add Stunt Skill"
                    ) {
                        viewModel.showingAddStuntSkill = true
                    }
                    .padding(.top, 40)
                } else {
                    ForEach(viewModel.tossSkills, id: \.objectID) { skill in
                        StuntSkillCard(skill: skill)
                            .environmentObject(skillViewModel)
                            .environmentObject(stuntGroupViewModel)
                    }
                }
            }
            .padding()
        }
    }

    private var stuntSectionsView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Header with add section button
                HStack {
                    Text("Routine Sections")
                        .font(.headline)
                    Spacer()
                    Button(action: {
                        viewModel.showingAddSection = true
                    }) {
                        HStack {
                            Image(systemName: "plus.circle.fill")
                            Text("New Section")
                        }
                        .font(.subheadline)
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding(.horizontal)
                
                if viewModel.sections.isEmpty {
                    EmptyStateView(
                        systemImage: "square.grid.3x3.fill",
                        title: "No Sections",
                        message: "Create a section to start organizing your routine",
                        actionTitle: "Create Section"
                    ) {
                        viewModel.showingAddSection = true
                    }
                    .padding(.top, 40)
                } else if viewModel.stuntGroups.isEmpty {
                    EmptyStateView(
                        systemImage: "person.3.fill",
                        title: "No Stunt Groups",
                        message: "Create stunt groups to assign to skills",
                        actionTitle: "Add Stunt Group"
                    ) {
                        viewModel.showingAddStuntGroup = true
                    }
                    .padding(.top, 40)
                } else {
                    Text("Tap a square to assign/unassign a stunt group to a skill.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .padding(.horizontal)

                    ForEach(viewModel.sections, id: \.name) { section in
                        SectionMatrixView(
                            sectionName: section.name,
                            skills: section.skills,
                            groups: viewModel.stuntGroups,
                            skillViewModel: skillViewModel,
                            viewContext: viewContext,
                            onAddSkill: {
                                viewModel.showingAddSkillForSection = section.name
                            }
                        )
                    }
                }
            }
            .padding(.vertical)
        }
    }
    
    // MARK: - Actions
    
    private func assignAllStuntGroups() async {
        guard let routine else { return }
        await skillViewModel.assignStuntGroupsToRoutine(routine)
    }
}

// MARK: - Supporting Types

enum StuntViewMode {
    case sections
    case groups
    case stuntSkills
    case tossSkills
}

struct StuntsTabPreview: PreviewProvider {
    static var previews: some View {
        let context = PersistenceController.preview.container.viewContext
        let team = Team(context: context)
        team.name = "Sample Team"
        
        return StuntsTab(
            team: team,
            routine: nil,
            onSwitchTeam: {},
            viewContext: context,
            skillViewModel: SkillViewModel(),
            stuntGroupViewModel: StuntGroupViewModel()
        )
        .environment(\.managedObjectContext, context)
        .environmentObject(StuntGroupViewModel())
        .environmentObject(SkillViewModel())
    }
}
