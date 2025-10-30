import CoreData
import Foundation
import SwiftUI
import Combine


/// Dedicated Stunts tab for managing all stunt-related elements in one place
/// Includes stunt groups, stunt skills, toss skills, and sequences
struct StuntsTab: View {
    enum SheetType: Identifiable {
        case addStuntGroup
        case addStuntSkill
        case addSection
        case addSequence // New case for adding a stunt sequence
        case addSkillForSection(String)
        var id: String { "\(self)" }
    }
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
        VStack(spacing: 0) {
            // View mode picker
            Picker("View", selection: $viewModel.selectedView) {
                Text("Sequences").tag(StuntViewMode.sequences)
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
                case .sequences:
                    stuntSequencesView
                case .groups:
                    stuntGroupsView
                case .stuntSkills:
                    stuntSkillsView
                case .tossSkills:
                    tossSkillsView
                }
            }
        }
        .sheet(item: $viewModel.activeSheet) { sheetType in // Now uses the defined SheetType
            switch sheetType {
            case .addStuntGroup:
                AddStuntGroupView(team: team, stuntGroupViewModel: stuntGroupViewModel)
                    .environmentObject(stuntGroupViewModel)
            case .addStuntSkill:
                if let routine = viewModel.routine {
                    AddSkillView(
                        routine: routine,
                        sectionName: "Stunts",
                        sectionNumber: Int16((routine.skills?.count ?? 0) + 1),
                        filterToStuntSkillsOnly: true
                    ).environmentObject(skillViewModel)
                }
            case .addSection:
                if let routine = viewModel.routine {
                    CreateSectionView(
                        routine: routine,
                        onComplete: { sectionName in
                            // Automatically create a placeholder skill to establish the new section
                            let skillService = SkillManagementService(context: viewContext)
                            _ = skillService.addSkill(to: routine, name: "New Skill", difficulty: "Level Appropriate", sectionName: sectionName, sectionNumber: Int16((routine.skills?.count ?? 0) + 1), categoryName: "Stunts")
                            // No need to show another sheet, the view will update automatically.
                        }
                    )
                }
            case .addSequence:
                if let routine = viewModel.routine {
                    AddSequenceView(routine: routine) { sequenceName, sectionName in
                        // Create a Skill flagged as a sequence
                        let sequence = Skill(context: viewContext)
                        sequence.id = UUID()
                        sequence.name = sequenceName
                        sequence.sectionName = sectionName
                        sequence.isSequence = true
                        sequence.routine = routine
                        try? viewContext.save()
                    }
                }
            case .addSkillForSection(let sectionName):
                if let routine = viewModel.routine {
                    AddSkillView(
                        routine: routine,
                        sectionName: sectionName,
                        sectionNumber: Int16((routine.skills?.count ?? 0) + 1),
                        filterToStuntSkillsOnly: true
                    ).environmentObject(skillViewModel)
                }
            }
        }
        .alert("Error Loading Data", isPresented: .constant(viewModel.errorMessage != nil)) {
            Button("OK") {
                viewModel.errorMessage = nil // Clear the error
            }
        } message: {
            Text(viewModel.errorMessage ?? "An unknown error occurred. Please try again.")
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
            onAddGroup: { viewModel.activeSheet = .addStuntGroup }
        )
        .environmentObject(stuntGroupViewModel)
    }
    
    private var stuntSkillsView: some View {
        StuntSkillsListView(
            skills: viewModel.stuntSkills,
            onAddSkill: { viewModel.activeSheet = .addStuntSkill }
        )
    }
    
    private var tossSkillsView: some View {
        TossSkillsListView(
            skills: viewModel.tossSkills,
            onAddSkill: { viewModel.activeSheet = .addStuntSkill }
        )
    }

    private var stuntSequencesView: some View {
        // This view now displays sequence skills (Skill where isSequence == true).
        StuntSequencesListView(sequences: viewModel.sequences,
            stuntGroups: viewModel.stuntGroups,
            onAddSection: { viewModel.activeSheet = .addSequence },
            onAddSkill: { sectionName in
                viewModel.activeSheet = .addSkillForSection(sectionName)
            }, onMoveSkill: { source, destination, sequence in
                Task { await viewModel.moveSkill(from: source, to: destination, in: sequence) }
            }, onDeleteSkill: { indexSet, sequence in
                Task { await viewModel.deleteSkill(at: indexSet, from: sequence) }
            }, onDeleteSequence: { sequence in
                Task { await viewModel.deleteSequence(sequence) }
            }, onToggleStuntAssignment: { skill, group in
                Task { await viewModel.toggleGroupAssignment(for: group, skill: skill) }
            },
            onAddGroup: { viewModel.activeSheet = .addStuntGroup }
        )
    }
    
    // MARK: - Actions
    
    private func assignAllStuntGroups() async {
        guard let routine else { return }
        await skillViewModel.assignStuntGroupsToRoutine(routine)
    }
}

// MARK: - Supporting Types

enum StuntViewMode: String {
    case sequences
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
