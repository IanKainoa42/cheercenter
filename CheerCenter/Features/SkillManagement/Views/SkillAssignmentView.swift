import SwiftUI
import CoreData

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
    
    @FetchRequest private var athletes: FetchedResults<Athlete>
    
    init(skill: Skill, forceStuntGroupAssignment: Bool = false) {
        self.skill = skill
        self.forceStuntGroupAssignment = forceStuntGroupAssignment
        // Get athletes from the same team as this skill's routine
        self._athletes = CoreDataRequestBuilder.createAthleteFetchRequest(from: skill)
    }
    
    private var isStuntSkill: Bool {
        return forceStuntGroupAssignment || skillViewModel.isStuntOrTossSkill(skill)
    }
    
    private var isIndividualSkill: Bool {
        return !isStuntSkill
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
        }
        .sheet(isPresented: $showingStuntGroupAssignment) {
            DynamicStuntPositionView(skill: skill)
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
                .fill(Color(.systemGray6))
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
                .fill(Color(.systemBlue).opacity(0.1))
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
                .fill(Color(.systemGray6))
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
                    showingStuntGroupAssignment = true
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
}

#Preview {
    let context = PersistenceController.shared.container.viewContext
    let skill = Skill(context: context)
    skill.id = UUID()
    skill.name = "Liberty"
    skill.difficulty = "Intermediate"
    skill.sectionName = "Stunts"
    
    return SkillAssignmentView(skill: skill)
        .environmentObject(AppStateManager.shared.skillViewModel)
        .environmentObject(AppStateManager.shared.stuntGroupViewModel)
}
