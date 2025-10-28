import CoreData
import SwiftUI

struct SkillAssignmentView: View {
    let skill: Skill
    let forceStuntGroupAssignment: Bool
    @EnvironmentObject var skillViewModel: SkillViewModel
    @EnvironmentObject var stuntGroupViewModel: StuntGroupViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    
    @State private var selectedAthletes: Set<NSManagedObjectID> = []
    @State private var isAssigning = false
    @State private var showingStuntGroupAssignment = false
    @State private var showingAthleteSelection = false
    @State private var pendingStuntGroupAssignment: StuntGroupAssignment?
    @State private var editingStuntGroup: StuntGroup?
    
    @FetchRequest private var athletes: FetchedResults<Athlete>
    
    init(skill: Skill, forceStuntGroupAssignment: Bool = false) {
        self.skill = skill
        self.forceStuntGroupAssignment = forceStuntGroupAssignment
        // Get athletes from the same team as this skill's routine
        self._athletes = CoreDataRequestBuilder.createAthleteFetchRequest(from: skill)
    }
    
    private var isStuntSkill: Bool {
        forceStuntGroupAssignment || skillViewModel.isStuntOrTossSkill(skill)
    }
    
    private var isIndividualSkill: Bool {
        !isStuntSkill
    }
    
    private var hasAssignments: Bool {
        if isStuntSkill {
            return (skill.stuntGroups?.count ?? 0) > 0
        } else {
            return (skill.athletes?.count ?? 0) > 0
        }
    }
    
    private var assignmentCount: Int {
        if isStuntSkill {
            return skill.stuntGroups?.count ?? 0
        } else {
            return skill.athletes?.count ?? 0
        }
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                // Skill Header
                skillHeaderView
                
                // Assignment Type Description
                assignmentDescriptionView
                
                // Current Assignments
                if hasAssignments {
                    currentAssignmentsView
                }
                
                // Assignment Actions
                assignmentActionsView
                
                Spacer()
            }
            .padding()
            .navigationTitle("Assign \(skill.name ?? "Skill")")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
        }
        .onAppear {
            loadExistingAssignments()
            if let team {
                stuntGroupViewModel.setTeam(team)
            }
        }
        .sheet(isPresented: $showingStuntGroupAssignment) {
            UnifiedStuntPositionView(
                skill: skill as NSManagedObject,
                attemptNumber: nil as Int?,
                athletes: sortedAthletes,
                initialAssignment: pendingStuntGroupAssignment ?? defaultStuntGroupAssignment(),
                onSave: { assignment in
                    Task {
                        await saveStuntGroupAssignment(assignment)
                    }
                },
                onCancel: {
                    editingStuntGroup = nil
                    pendingStuntGroupAssignment = nil
                    showingStuntGroupAssignment = false
                }
            )
            .environmentObject(skillViewModel)
            .environmentObject(stuntGroupViewModel)
        }
        .sheet(isPresented: $showingAthleteSelection) {
            AthleteSelectionSheet(
                skill: skill,
                selectedAthletes: $selectedAthletes,
                athletes: Array(athletes)
            )
            .environmentObject(skillViewModel)
        }
    }
    
    private var skillHeaderView: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(skill.name ?? "Unknown Skill")
                .font(.title2.weight(.semibold))
            
            HStack {
                Text(skill.difficulty ?? "Unknown Difficulty")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                Spacer()
                
                Text(skill.sectionName ?? "Unknown Section")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.gray.opacity(0.1))
        )
    }
    
    private var assignmentDescriptionView: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: isStuntSkill ? "person.3.fill" : "person.fill")
                    .foregroundColor(.blue)
                
                Text(isStuntSkill ? "Group Skill Assignment" : "Individual Skill Assignment")
                    .font(.headline)
            }
            
            Text(isStuntSkill ?
                 "This skill requires a stunt group with specific positions (flyer, bases, spotter)." :
                 "This skill can be assigned to individual athletes.")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.blue.opacity(0.1))
        )
    }
    
    private var currentAssignmentsView: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Current Assignments")
                    .font(.headline)
                
                Spacer()
                
                Text("\(assignmentCount) assigned")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            
            if isStuntSkill {
                stuntGroupAssignmentsView
            } else {
                athleteAssignmentsView
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.gray.opacity(0.1))
        )
    }
    
    private var stuntGroupAssignmentsView: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let stuntGroups = CoreDataSafetyUtils.safeGetObjects(skill.stuntGroups, as: StuntGroup.self) {
                ForEach(Array(stuntGroups), id: \.objectID) { stuntGroup in
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(stuntGroup.name ?? "Unnamed Group")
                                .font(.subheadline.weight(.medium))
                            
                            Text("Flyer: \(stuntGroup.flyer?.name ?? "None")")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        
                        Spacer()
                        
                        Button("Remove") {
                            removeStuntGroup(stuntGroup)
                        }
                        .font(.caption)
                        .foregroundColor(.red)
                    }
                    .padding(.vertical, 4)
                }
            }
        }
    }
    
    private var athleteAssignmentsView: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let athletes = CoreDataSafetyUtils.safeGetObjects(skill.athletes, as: Athlete.self) {
                ForEach(Array(athletes), id: \.objectID) { athlete in
                    HStack {
                        Text(athlete.name ?? "Unknown Athlete")
                            .font(.subheadline)
                        
                        Spacer()
                        
                        Button("Remove") {
                            removeAthlete(athlete)
                        }
                        .font(.caption)
                        .foregroundColor(.red)
                    }
                    .padding(.vertical, 4)
                }
            }
        }
    }
    
    private var assignmentActionsView: some View {
        VStack(spacing: 12) {
            if isStuntSkill {
                Button(action: {
                    if hasAssignments, let context = existingGroupContext() {
                        openStuntGroupAssignment(with: context.assignment, editingGroup: context.group)
                    } else {
                        openStuntGroupAssignment()
                    }
                }) {
                    HStack {
                        Image(systemName: "person.3.fill")
                        Text(hasAssignments ? "Modify Stunt Group" : "Create Stunt Group")
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.blue)
                    .foregroundColor(.white)
                    .cornerRadius(12)
                }
                .disabled(isAssigning)
                
                if hasIndividualAssignments && !hasAssignments {
                    Button(action: {
                        if let suggestion = suggestionFromIndividualAssignments() {
                            openStuntGroupAssignment(with: suggestion)
                        } else {
                            openStuntGroupAssignment()
                        }
                    }) {
                        HStack {
                            Image(systemName: "person.fill.badge.plus")
                            Text("Convert Athlete Assignment")
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.orange)
                        .foregroundColor(.white)
                        .cornerRadius(12)
                    }
                    .disabled(isAssigning)
                }
            } else {
                Button(action: {
                    showingAthleteSelection = true
                }) {
                    HStack {
                        Image(systemName: "person.fill")
                        Text(hasAssignments ? "Modify Athletes" : "Assign Athletes")
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.blue)
                    .foregroundColor(.white)
                    .cornerRadius(12)
                }
            }
            
            if hasAssignments {
                Button(action: {
                    clearAllAssignments()
                }) {
                    HStack {
                        Image(systemName: "trash")
                        Text("Clear All Assignments")
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.red)
                    .foregroundColor(.white)
                    .cornerRadius(12)
                }
                .disabled(isAssigning)
            }
        }
    }
    
    private func loadExistingAssignments() {
        if isIndividualSkill {
            if let athletes = CoreDataSafetyUtils.safeGetObjects(skill.athletes, as: Athlete.self) {
                selectedAthletes = Set(athletes.map { $0.objectID })
            }
        }
    }
    
    private func removeStuntGroup(_ stuntGroup: StuntGroup) {
        skillViewModel.unassignStuntGroup(stuntGroup, from: skill, context: viewContext)
    }
    
    private func removeAthlete(_ athlete: Athlete) {
        skillViewModel.unassignAthlete(athlete, from: skill, context: viewContext)
    }
    
    private func clearAllAssignments() {
        if isStuntSkill {
            if let stuntGroups = CoreDataSafetyUtils.safeGetObjects(skill.stuntGroups, as: StuntGroup.self) {
                for stuntGroup in stuntGroups {
                    skillViewModel.unassignStuntGroup(stuntGroup, from: skill, context: viewContext)
                }
            }
        } else {
            if let athletes = CoreDataSafetyUtils.safeGetObjects(skill.athletes, as: Athlete.self) {
                for athlete in athletes {
                    skillViewModel.unassignAthlete(athlete, from: skill, context: viewContext)
                }
            }
        }
    }
    
    private var sortedAthletes: [Athlete] {
        Array(athletes).sorted { ($0.name ?? "") < ($1.name ?? "") }
    }
    
    private var individualAssignments: [Athlete] {
        guard let assigned = CoreDataSafetyUtils.safeGetObjects(skill.athletes, as: Athlete.self) else { return [] }
        return assigned.sorted { ($0.name ?? "") < ($1.name ?? "") }
    }
    
    private var hasIndividualAssignments: Bool {
        !individualAssignments.isEmpty
    }
    
    private var team: Team? {
        skill.routine?.team
    }
    
    private func defaultStuntGroupAssignment() -> StuntGroupAssignment {
        StuntGroupAssignment(groupName: skill.name)
    }
    
    private func openStuntGroupAssignment(with assignment: StuntGroupAssignment? = nil, editingGroup: StuntGroup? = nil) {
        pendingStuntGroupAssignment = assignment ?? defaultStuntGroupAssignment()
        editingStuntGroup = editingGroup
        showingStuntGroupAssignment = true
    }
    
    private func suggestionFromIndividualAssignments() -> StuntGroupAssignment? {
        guard let flyer = individualAssignments.first else { return nil }
        return StuntGroupAssignment(
            flyer: flyer,
            groupName: skill.name
        )
    }
    
    private var primaryStuntGroup: StuntGroup? {
        guard let stuntGroups = CoreDataSafetyUtils.safeGetObjects(skill.stuntGroups, as: StuntGroup.self) else { return nil }
        return stuntGroups.sorted { ($0.name ?? "") < ($1.name ?? "") }.first
    }
    
    private func existingGroupContext() -> (assignment: StuntGroupAssignment, group: StuntGroup)? {
        guard let group = primaryStuntGroup else { return nil }
        let assignment = StuntGroupAssignment(
            flyer: group.flyer,
            spotter: group.spotter,
            mainBase: group.mainBase,
            sideBase: group.sideBase,
            frontSpot: group.frontSpot,
            groupName: group.name
        )
        return (assignment, group)
    }
    
    @MainActor
    private func saveStuntGroupAssignment(_ assignment: StuntGroupAssignment) async {
        guard let team else {
            print("🚫 Cannot save stunt group assignment: team not found for skill \(skill.name ?? "Unknown")")
            return
        }
        
        isAssigning = true
        defer { isAssigning = false }
        
        if let group = editingStuntGroup {
            do {
                try await stuntGroupViewModel.updateStuntGroup(
                    group,
                    name: assignment.groupName ?? group.name ?? (skill.name ?? "Stunt Group"),
                    flyer: assignment.flyer,
                    spotter: assignment.spotter,
                    mainBase: assignment.mainBase,
                    sideBase: assignment.sideBase,
                    frontSpot: assignment.frontSpot
                )
            } catch {
                print("⚠️ Failed to update stunt group: \(error.localizedDescription)")
            }
        } else {
            do {
                try await stuntGroupViewModel.createDynamicStuntGroup(
                    for: skill,
                    team: team,
                    flyer: assignment.flyer,
                    spotter: assignment.spotter,
                    mainBase: assignment.mainBase,
                    sideBase: assignment.sideBase,
                    frontSpot: assignment.frontSpot
                )
            } catch {
                print("⚠️ Failed to create dynamic stunt group: \(error.localizedDescription)")
            }
        }
        
        removeIndividualAssignmentsForStuntSkill()
        pendingStuntGroupAssignment = nil
        editingStuntGroup = nil
        showingStuntGroupAssignment = false
        loadExistingAssignments()
    }
    
    private func removeIndividualAssignmentsForStuntSkill() {
        guard let athletes = CoreDataSafetyUtils.safeGetObjects(skill.athletes, as: Athlete.self) else { return }
        for athlete in athletes {
            skillViewModel.unassignAthlete(athlete, from: skill, context: viewContext)
        }
    }
}

// Remove legacy preview as the structure and relay for assignment views have been changed and should be demoed elsewhere.

