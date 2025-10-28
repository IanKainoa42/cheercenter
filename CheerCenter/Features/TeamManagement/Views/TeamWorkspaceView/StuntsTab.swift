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
                    skillViewModel: skillViewModel,
                    onComplete: {
                        viewModel.showingAddSection = false
                    }
                )
                .environmentObject(skillViewModel)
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
        ScrollView {
            LazyVStack(spacing: 12) {
                if viewModel.stuntGroups.isEmpty {
                    EmptyStateView(
                        systemImage: "person.3.fill",
                        title: "No Stunt Groups",
                        message: "Create stunt groups to assign to your stunt and toss skills",
                        actionTitle: "Add Stunt Group"
                    ) {
                        viewModel.showingAddStuntGroup = true
                    }
                    .padding(.top, 40)
                } else {
                    ForEach(viewModel.stuntGroups, id: \.objectID) { group in
                        StuntGroupCard(stuntGroup: group, routine: routine, team: team)
                            .environmentObject(stuntGroupViewModel)
                            .environmentObject(skillViewModel)
                    }
                }
            }
            .padding()
        }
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

// MARK: - Stunt Group Card Components

private struct StuntGroupHeader: View {
    let stuntGroup: StuntGroup
    let memberCount: Int
    
    var body: some View {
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
    }
}

private struct StuntGroupMembers: View {
    let stuntGroup: StuntGroup
    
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
    }
    
    private func memberRow(role: String, athlete: Athlete) -> some View {
        HStack {
            Text(role + ":")
                .foregroundColor(.secondary)
            Text(athlete.name ?? "Unknown")
        }
    }
}

private struct StuntGroupAssignedSkills: View {
    let assignedSkills: [Skill]
    
    var body: some View {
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
    }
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
            StuntGroupHeader(stuntGroup: stuntGroup, memberCount: memberCount)
            
            StuntGroupMembers(stuntGroup: stuntGroup)
            
            StuntGroupAssignedSkills(assignedSkills: assignedSkills)
            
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
                .fill(Color(UIColor.systemBackground))
                .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)
        )
        .sheet(isPresented: $showingEditSheet) {
            EditStuntGroupView(stuntGroup: stuntGroup, stuntGroupViewModel: stuntGroupViewModel)
                .environmentObject(stuntGroupViewModel)
        }
    }
}

// MARK: - Stunt Skill Card Components

private struct StuntSkillHeader: View {
    let skill: Skill
    let hasAssignments: Bool
    
    var body: some View {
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
            
            if !hasAssignments {
                Image(systemName: "exclamationmark.circle.fill")
                    .foregroundColor(.orange)
            }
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

private struct StuntSkillAssignedGroups: View {
    let assignedGroups: [StuntGroup]
    
    var body: some View {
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
            StuntSkillHeader(skill: skill, hasAssignments: !assignedGroups.isEmpty)
            
            StuntSkillAssignedGroups(assignedGroups: assignedGroups)
            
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
                .fill(Color(UIColor.systemBackground))
                .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)
        )
        .sheet(isPresented: $showingAssignmentSheet) {
            SkillAssignmentView(skill: skill, forceStuntGroupAssignment: true)
                .environmentObject(skillViewModel)
                .environmentObject(stuntGroupViewModel)
        }
    }
}


// MARK: - Section Matrix View

private struct SectionMatrixView: View {
    let sectionName: String
    let skills: [Skill]
    let groups: [StuntGroup]
    let skillViewModel: SkillViewModel
    let viewContext: NSManagedObjectContext
    let onAddSkill: () -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(sectionName)
                    .font(.headline)
                Spacer()
                Button(action: onAddSkill) {
                    HStack {
                        Image(systemName: "plus.circle.fill")
                        Text("Add Skill")
                    }
                    .font(.caption)
                }
                .buttonStyle(.bordered)
            }
            .padding(.horizontal)
            
            if skills.isEmpty {
                EmptyStateView(
                    systemImage: "star.circle",
                    title: "No Skills",
                    message: "Add skills to this section",
                    actionTitle: "Add Skill"
                ) {
                    onAddSkill()
                }
                .padding()
            } else {
                ScrollView([.horizontal, .vertical]) {
                    VStack(alignment: .leading, spacing: 8) {
                        StuntSectionsHeaderRow(groups: groups)
                        
                        ForEach(skills, id: \.objectID) { skill in
                            StuntSectionsRow(
                                skill: skill,
                                groups: groups,
                                skillViewModel: skillViewModel,
                                viewContext: viewContext
                            )
                        }
                    }
                    .padding()
                }
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color(UIColor.secondarySystemBackground))
                )
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .padding(.horizontal)
            }
        }
        .padding(.vertical)
    }
}

// MARK: - Create Section View

private struct CreateSectionView: View {
    let routine: Routine?
    let skillViewModel: SkillViewModel
    let onComplete: () -> Void
    
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    @State private var sectionName = ""
    @State private var errorMessage: String?
    
    private let commonSectionNames = [
        "Opening", "Standing Tumbling 1", "Standing Tumbling 2",
        "Running Tumbling 1", "Running Tumbling 2", "Tosses",
        "Jumps", "Stunts", "Pyramid 1", "Pyramid 2", "Dance"
    ]
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Section Name") {
                    TextField("Enter section name", text: $sectionName)
                        .autocapitalization(.words)
                }
                
                Section("Common Sections") {
                    ForEach(commonSectionNames, id: \.self) { name in
                        Button(action: {
                            sectionName = name
                        }) {
                            HStack {
                                Text(name)
                                if sectionName == name {
                                    Spacer()
                                    Image(systemName: "checkmark")
                                        .foregroundColor(.blue)
                                }
                            }
                        }
                    }
                }
                
                if let errorMessage {
                    Section {
                        Text(errorMessage)
                            .foregroundColor(.red)
                    }
                }
            }
            .navigationTitle("New Section")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") {
                        createSection()
                    }
                    .disabled(sectionName.isEmpty)
                }
            }
        }
    }
    
    private func createSection() {
        guard let routine = routine, !sectionName.isEmpty else { return }
        
        // Just dismiss - the section will be created when the first skill is added
        onComplete()
        dismiss()
    }
}

// MARK: - Stunt Sections Matrix

private struct StuntSectionsMatrixView: View {
    let title: String
    let skills: [Skill]
    let groups: [StuntGroup]
    let skillViewModel: SkillViewModel
    let viewContext: NSManagedObjectContext

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.headline)

            ScrollView([.horizontal, .vertical]) {
                VStack(alignment: .leading, spacing: 12) {
                    StuntSectionsHeaderRow(groups: groups)

                    ForEach(skills, id: \.objectID) { skill in
                        StuntSectionsRow(
                            skill: skill,
                            groups: groups,
                            skillViewModel: skillViewModel,
                            viewContext: viewContext
                        )
                    }
                }
                .padding()
            }
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(UIColor.secondarySystemBackground))
            )
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }
}

private struct StuntSectionsHeaderRow: View {
    let groups: [StuntGroup]

    var body: some View {
        HStack(spacing: 12) {
            Text("Skill")
                .font(.caption.weight(.semibold))
                .frame(width: 160, alignment: .leading)

            ForEach(groups, id: \.objectID) { group in
                Text(group.name ?? "Group")
                    .font(.caption.weight(.semibold))
                    .frame(width: 72)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
            }
        }
    }
}

private struct StuntSectionsRow: View {
    @ObservedObject var skill: Skill
    let groups: [StuntGroup]
    let skillViewModel: SkillViewModel
    let viewContext: NSManagedObjectContext

    var body: some View {
        HStack(spacing: 12) {
            Text(skill.name ?? "Unknown Skill")
                .font(.subheadline)
                .frame(width: 160, alignment: .leading)
                .lineLimit(1)
                .truncationMode(.tail)

            ForEach(groups, id: \.objectID) { group in
                StuntAssignmentToggle(
                    skill: skill,
                    group: group,
                    skillViewModel: skillViewModel,
                    viewContext: viewContext
                )
            }
        }
    }
}

private struct StuntAssignmentToggle: View {
    @ObservedObject var skill: Skill
    @ObservedObject var group: StuntGroup
    let skillViewModel: SkillViewModel
    let viewContext: NSManagedObjectContext

    private var isAssigned: Bool {
        guard let stuntGroups = skill.stuntGroups as? Set<StuntGroup> else { return false }
        return stuntGroups.contains { $0.objectID == group.objectID }
    }

    var body: some View {
        Button(action: toggleAssignment) {
            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .stroke(isAssigned ? Color.accentColor : Color.gray.opacity(0.4), lineWidth: 1)
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(isAssigned ? Color.accentColor : Color.clear)
                    )
                    .frame(width: 44, height: 44)

                if isAssigned {
                    Image(systemName: "checkmark")
                        .foregroundColor(.white)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(group.name ?? "Group") assigned to \(skill.name ?? "Skill")")
        .accessibilityValue(isAssigned ? "Assigned" : "Not Assigned")
    }

    private func toggleAssignment() {
        if isAssigned {
            skillViewModel.unassignStuntGroup(group, from: skill, context: viewContext)
        } else {
            skillViewModel.assignStuntGroup(group, to: skill, context: viewContext)
        }
    }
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
