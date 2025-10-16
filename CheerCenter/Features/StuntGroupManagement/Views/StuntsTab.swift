import CoreData
import SwiftUI

// MARK: - Constants

private enum StuntCategoryNames {
    static let stunt = "Stunt"
    static let toss = "Toss"
    static let stunts = "Stunts"
    static let tosses = "Tosses"
}

private enum SkillPredicates {
    static let stuntSkills = "routine == %@ AND (category.name == %@ OR category.name == %@)"
    static let tossSkills = "routine == %@ AND (category.name == %@ OR category.name == %@)"
}

/// Dedicated Stunts tab for managing all stunt-related elements in one place
/// Includes stunt groups, stunt skills, toss skills, and sequences
struct StuntsTab: View {
    let team: Team
    let routine: Routine?
    let onSwitchTeam: () -> Void
    
    @EnvironmentObject var stuntGroupViewModel: StuntGroupViewModel
    @EnvironmentObject var skillViewModel: SkillViewModel
    
    @State private var selectedView: StuntViewMode = .groups
    @State private var showingAddStuntGroup = false
    @State private var showingAddStuntSkill = false
    
    @FetchRequest private var stuntGroups: FetchedResults<StuntGroup>
    @FetchRequest private var stuntSkills: FetchedResults<Skill>
    @FetchRequest private var tossSkills: FetchedResults<Skill>
    
    init(team: Team, routine: Routine?, onSwitchTeam: @escaping () -> Void) {
        self.team = team
        self.routine = routine
        self.onSwitchTeam = onSwitchTeam
        
        // Fetch stunt groups for this team
        self._stuntGroups = FetchRequest<StuntGroup>(
            sortDescriptors: [NSSortDescriptor(keyPath: \StuntGroup.name, ascending: true)],
            predicate: NSPredicate(format: "team == %@", team)
        )
        
        // Fetch stunt and toss skills by category
        if let routine = routine {
            self._stuntSkills = FetchRequest<Skill>(
                sortDescriptors: [NSSortDescriptor(keyPath: \Skill.sectionOrder, ascending: true)],
                predicate: NSPredicate(format: SkillPredicates.stuntSkills, routine, StuntCategoryNames.stunt, StuntCategoryNames.stunts)
            )
            
            self._tossSkills = FetchRequest<Skill>(
                sortDescriptors: [NSSortDescriptor(keyPath: \Skill.sectionOrder, ascending: true)],
                predicate: NSPredicate(format: SkillPredicates.tossSkills, routine, StuntCategoryNames.toss, StuntCategoryNames.tosses)
            )
        } else {
            self._stuntSkills = FetchRequest<Skill>(
                sortDescriptors: [],
                predicate: NSPredicate(format: "routine == nil")
            )
            
            self._tossSkills = FetchRequest<Skill>(
                sortDescriptors: [],
                predicate: NSPredicate(format: "routine == nil")
            )
        }
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // View mode picker
                Picker("View", selection: $selectedView) {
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
                    switch selectedView {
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
                toolbarContent
            }
            .sheet(isPresented: $showingAddStuntGroup) {
                AddStuntGroupView(team: team)
                    .environmentObject(stuntGroupViewModel)
            }
            .sheet(isPresented: $showingAddStuntSkill) {
                Group {
                    if let routine = routine {
                        AddSkillView(
                            routine: routine,
                            sectionName: "Stunts",
                            sectionNumber: Int16((routine.skills?.count ?? 0) + 1)
                        )
                        .environmentObject(skillViewModel)
                    } else {
                        EmptyView()
                    }
                }
            }
        }
    }
    
    // MARK: - Toolbar
    
    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .navigationBarTrailing) {
            Menu {
                Button(action: { showingAddStuntGroup = true }) {
                    Label("Add Stunt Group", systemImage: "person.3.fill")
                }
                .accessibilityLabel("Add Stunt Group")
                .accessibilityHint("Create a new stunt group for this team")
                
                if routine != nil {
                    Button(action: { showingAddStuntSkill = true }) {
                        Label("Add Stunt Skill", systemImage: "star.fill")
                    }
                    .accessibilityLabel("Add Stunt Skill")
                    .accessibilityHint("Add a new stunt skill to the routine")
                    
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
        ScrollView {
            LazyVStack(spacing: 12) {
                if stuntGroups.isEmpty {
                    EmptyStateView(
                        systemImage: "person.3.fill",
                        title: "No Stunt Groups",
                        message: "Create stunt groups to assign to your stunt and toss skills",
                        actionTitle: "Add Stunt Group"
                    ) {
                        showingAddStuntGroup = true
                    }
                    .padding(.top, 40)
                } else {
                    ForEach(Array(stuntGroups), id: \.objectID) { group in
                        applyEnvironment(to: StuntGroupCard(stuntGroup: group, routine: routine, team: team))
                    }
                }
            }
            .padding()
        }
    }
    
    private var stuntSkillsView: some View {
        ScrollView {
            LazyVStack(spacing: 12) {
                if stuntSkills.isEmpty {
                    EmptyStateView(
                        systemImage: "star.fill",
                        title: "No Stunt Skills",
                        message: "Add stunt skills to your routine from the Routine tab",
                        actionTitle: "Add Stunt Skill"
                    ) {
                        showingAddStuntSkill = true
                    }
                    .padding(.top, 40)
                } else {
                    ForEach(Array(stuntSkills), id: \.objectID) { skill in
                        applyEnvironment(to: StuntSkillCard(skill: skill))
                    }
                }
            }
            .padding()
        }
    }
    
    private var tossSkillsView: some View {
        ScrollView {
            LazyVStack(spacing: 12) {
                if tossSkills.isEmpty {
                    EmptyStateView(
                        systemImage: "figure.fall",
                        title: "No Toss Skills",
                        message: "Add toss skills to your routine from the Routine tab",
                        actionTitle: "Add Stunt Skill"
                    ) {
                        showingAddStuntSkill = true
                    }
                    .padding(.top, 40)
                } else {
                    ForEach(Array(tossSkills), id: \.objectID) { skill in
                        applyEnvironment(to: StuntSkillCard(skill: skill))
                    }
                }
            }
            .padding()
        }
    }
    
    // MARK: - Actions
    
    private func assignAllStuntGroups() async {
        guard let routine = routine else { return }
        await skillViewModel.assignStuntGroupsToRoutine(routine)
    }
    
    // MARK: - Environment Helpers
    
    /// Apply environment objects to a view
    private func applyEnvironment<T: View>(to view: T) -> some View {
        view
            .environmentObject(stuntGroupViewModel)
            .environmentObject(skillViewModel)
    }
}

// MARK: - Supporting Types

enum StuntViewMode {
    case groups
    case stuntSkills
    case tossSkills
}

// MARK: - Stunt Group Card

struct StuntGroupCard: View {
    let stuntGroup: StuntGroup
    let routine: Routine?
    let team: Team
    
    @EnvironmentObject var stuntGroupViewModel: StuntGroupViewModel
    @EnvironmentObject var skillViewModel: SkillViewModel
    @State private var showingEditSheet = false
    
    private var assignedSkills: [Skill] {
        guard let skills = stuntGroup.skills as? Set<Skill> else { return [] }
        return Array(skills).sorted { ($0.name ?? "") < ($1.name ?? "") }
    }
    
    private var memberCount: Int {
        var count = 0
        if stuntGroup.flyer != nil { count += 1 }
        if stuntGroup.spotter != nil { count += 1 }
        if stuntGroup.mainBase != nil { count += 1 }
        if stuntGroup.sideBase != nil { count += 1 }
        if stuntGroup.frontSpot != nil { count += 1 }
        return count
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header
            HStack {
                Image(systemName: "person.3.fill")
                    .foregroundColor(.blue)
                
                Text(stuntGroup.name ?? "Unnamed Group")
                    .font(.headline)
                
                Spacer()
                
                Text("\(memberCount)/5")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            // Members
            if memberCount > 0 {
                VStack(alignment: .leading, spacing: 4) {
                    if let flyer = stuntGroup.flyer {
                        memberRow(role: "Flyer", athlete: flyer)
                    }
                    if let spotter = stuntGroup.spotter {
                        memberRow(role: "Spotter", athlete: spotter)
                    }
                    if let mainBase = stuntGroup.mainBase {
                        memberRow(role: "Main Base", athlete: mainBase)
                    }
                    if let sideBase = stuntGroup.sideBase {
                        memberRow(role: "Side Base", athlete: sideBase)
                    }
                    if let frontSpot = stuntGroup.frontSpot {
                        memberRow(role: "Front Spot", athlete: frontSpot)
                    }
                }
                .font(.caption)
            }
            
            // Assigned Skills
            if !assignedSkills.isEmpty {
                Divider()
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("Assigned Skills")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    ForEach(assignedSkills, id: \.objectID) { skill in
                        Text("• \(skill.name ?? "Unknown")")
                            .font(.caption)
                    }
                }
            }
            
            // Actions
            HStack {
                Button(action: { showingEditSheet = true }) {
                    Label("Edit", systemImage: "pencil")
                        .font(.caption)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .accessibilityLabel("Edit Stunt Group")
                .accessibilityHint("Edit this stunt group's members and assignments")
                
                Spacer()
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(.systemBackground))
                .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)
        )
        .sheet(isPresented: $showingEditSheet) {
            EditStuntGroupView(stuntGroup: stuntGroup, team: stuntGroup.team ?? team)
                .environmentObject(stuntGroupViewModel)
        }
    }
    
    private func memberRow(role: String, athlete: Athlete) -> some View {
        HStack {
            Text(role + ":")
                .foregroundColor(.secondary)
            Text(athlete.name ?? "Unknown")
        }
    }
}

// MARK: - Stunt Skill Card

struct StuntSkillCard: View {
    let skill: Skill
    
    @EnvironmentObject var skillViewModel: SkillViewModel
    @EnvironmentObject var stuntGroupViewModel: StuntGroupViewModel
    @State private var showingAssignmentSheet = false
    
    private var assignedGroups: [StuntGroup] {
        guard let groups = skill.stuntGroups as? Set<StuntGroup> else { return [] }
        return Array(groups).sorted { ($0.name ?? "") < ($1.name ?? "") }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(skill.name ?? "Unknown Skill")
                        .font(.headline)
                    
                    HStack {
                        Text(skill.difficulty ?? "Unknown")
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(difficultyColor)
                            .foregroundColor(.white)
                            .cornerRadius(6)
                        
                        Text(skill.sectionName ?? "Unknown Section")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                
                Spacer()
                
                if assignedGroups.isEmpty {
                    Image(systemName: "exclamationmark.circle.fill")
                        .foregroundColor(.orange)
                }
            }
            
            // Assigned Groups
            if !assignedGroups.isEmpty {
                Divider()
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("Assigned Groups")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    ForEach(assignedGroups, id: \.objectID) { group in
                        Text("• \(group.name ?? "Unknown")")
                            .font(.caption)
                    }
                }
            } else {
                Text("No stunt groups assigned")
                    .font(.caption)
                    .foregroundColor(.orange)
            }
            
            // Actions
            HStack {
                Button(action: { showingAssignmentSheet = true }) {
                    Label(assignedGroups.isEmpty ? "Assign Group" : "Manage Groups", systemImage: "person.3.fill")
                        .font(.caption)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .accessibilityLabel(assignedGroups.isEmpty ? "Assign Group" : "Manage Groups")
                .accessibilityHint(assignedGroups.isEmpty ? "Assign stunt groups to this skill" : "Manage stunt group assignments for this skill")
                
                Spacer()
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(.systemBackground))
                .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)
        )
        .sheet(isPresented: $showingAssignmentSheet) {
            SkillAssignmentView(skill: skill, forceStuntGroupAssignment: true)
                .environmentObject(skillViewModel)
                .environmentObject(stuntGroupViewModel)
        }
    }
    
    private var difficultyColor: Color {
        switch skill.difficulty {
        case "Level Appropriate":
            return .blue
        case "Advanced Level Appropriate":
            return .orange
        case "Elite Level Appropriate":
            return .red
        default:
            return .gray
        }
    }
}

// MARK: - Stunt Summary Card

struct StuntSummaryCard: View {
    let groupCount: Int
    let stuntSkillCount: Int
    let tossSkillCount: Int
    
    var body: some View {
        VStack(spacing: 12) {
            Text("Stunt Summary")
                .font(.headline)
            
            HStack(spacing: 20) {
                summaryItem(count: groupCount, label: "Groups", icon: "person.3.fill", color: .blue)
                summaryItem(count: stuntSkillCount, label: "Stunts", icon: "star.fill", color: .green)
                summaryItem(count: tossSkillCount, label: "Tosses", icon: "figure.fall", color: .orange)
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(.systemGray6))
        )
    }
    
    private func summaryItem(count: Int, label: String, icon: String, color: Color) -> some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(color)
            
            Text("\(count)")
                .font(.title.bold())
            
            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

#Preview {
    let context = PersistenceController.preview.container.viewContext

    // Create a sample team
    let team = Team(context: context)
    team.id = UUID()
    team.name = "Sample Team"
    team.level = 1
    team.createdDate = Date()

    // Create a sample routine linked to the team
    let routine = Routine(context: context)
    routine.id = UUID()
    routine.createdDate = Date()
    routine.team = team

    // Create view models for preview
    let stuntGroupViewModel = StuntGroupViewModel()
    let skillViewModel = SkillViewModel()

    return StuntsTab(team: team, routine: routine, onSwitchTeam: {})
        .environment(\.managedObjectContext, context)
        .environmentObject(stuntGroupViewModel)
        .environmentObject(skillViewModel)
}
