import SwiftUI
import CoreData

struct SkillAssignmentView: View {
    let skill: Skill
    @EnvironmentObject var skillViewModel: SkillViewModel
    @EnvironmentObject var stuntGroupViewModel: StuntGroupViewModel
    @Environment(\.dismiss) private var dismiss
    
    @FetchRequest private var athletes: FetchedResults<Athlete>
    
    init(skill: Skill) {
        self.skill = skill
        // Get all athletes from the same team as this skill's section's routine
        if let team = skill.section?.routine?.team {
            self._athletes = FetchRequest<Athlete>(
                sortDescriptors: [NSSortDescriptor(keyPath: \Athlete.name, ascending: true)],
                predicate: NSPredicate(format: "team == %@", team)
            )
        } else {
            // Fallback if no team found
            self._athletes = FetchRequest<Athlete>(
                sortDescriptors: [NSSortDescriptor(keyPath: \Athlete.name, ascending: true)]
            )
        }
    }
    
    var body: some View {
        // Check if this is a stunt skill and redirect to stunt group assignment
        if skillViewModel.isStuntSkill(skill.name ?? "") {
            StuntGroupAssignmentView(skill: skill)
                .environmentObject(skillViewModel)
                .environmentObject(stuntGroupViewModel)
        } else {
            athleteAssignmentView
        }
    }
    
    private var athleteAssignmentView: some View {
        NavigationView {
            VStack {
                // Skill Info Header
                VStack(spacing: 8) {
                    HStack {
                        Text(skill.name ?? "Unnamed Skill")
                            .font(.title2)
                            .fontWeight(.bold)
                        
                        if skill.isSequence {
                            Image(systemName: "arrow.triangle.2.circlepath")
                                .foregroundColor(.blue)
                        }
                    }
                    
                    Text(skill.difficulty ?? "Unknown")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 4)
                        .background(Color(.systemGray5))
                        .cornerRadius(8)
                    
                    if skill.isSequence, let _ = skill.sequenceSkills {
                        VStack(spacing: 4) {
                            Text("Sequence Skills:")
                                .font(.caption)
                                .fontWeight(.semibold)
                            
                            let skillCounts = skillViewModel.getSequenceSkillCounts(for: skill)
                            ForEach(Array(skillCounts.keys.sorted()), id: \.self) { skillName in
                                HStack {
                                    Text(skillName)
                                        .font(.caption)
                                    Spacer()
                                    Text("\(skillCounts[skillName] ?? 0)")
                                        .font(.caption)
                                        .fontWeight(.bold)
                                        .foregroundColor(.blue)
                                }
                            }
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Color.blue.opacity(0.1))
                        .cornerRadius(8)
                    }
                    
                    Text("\(getTotalAthletesForSkill(skill)) athletes assigned")
                        .font(.caption)
                        .foregroundColor(.blue)
                }
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(12)
                .padding(.horizontal)
                
                // Athletes List
                if athletes.isEmpty {
                    VStack(spacing: 20) {
                        Image(systemName: "person.3")
                            .font(.system(size: 60))
                            .foregroundColor(.secondary)
                        
                        Text("No athletes available")
                            .font(.title2)
                            .foregroundColor(.secondary)
                        
                        Text("Add athletes to the team first")
                            .font(.body)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding()
                } else {
                    List {
                        ForEach(athletes, id: \.id) { athlete in
                            HStack {
                                Image(systemName: skillViewModel.isAthleteAssigned(athlete, to: skill) ? "checkmark.circle.fill" : "circle")
                                    .font(.title2)
                                    .foregroundColor(skillViewModel.isAthleteAssigned(athlete, to: skill) ? .green : .gray)
                                
                                Text(athlete.name ?? "Unnamed Athlete")
                                    .font(.body)
                                
                                Spacer()
                                
                                if skillViewModel.isAthleteAssigned(athlete, to: skill) {
                                    Text("Assigned")
                                        .font(.caption)
                                        .foregroundColor(.green)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(Color.green.opacity(0.1))
                                        .cornerRadius(4)
                                }
                            }
                            .contentShape(Rectangle())
                            .onTapGesture {
                                if skillViewModel.isAthleteAssigned(athlete, to: skill) {
                                    // Find the specific skill instance for this athlete and delete it
                                    if let skillInstance = skillViewModel.getSkillInstance(for: athlete, skillTemplate: skill) {
                                        skillViewModel.deleteSkill(skillInstance)
                                    }
                                } else {
                                    skillViewModel.assignAthlete(athlete, to: skill)
                                }
                            }
                        }
                    }
                    .listStyle(PlainListStyle())
                }
            }
            .navigationTitle("Assign Athletes")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
    
    private func getTotalAthletesForSkill(_ skill: Skill) -> Int {
        guard let skillContext = skill.managedObjectContext,
              let skillName = skill.name,
              let section = skill.section else { return 0 }
        
        let request: NSFetchRequest<Skill> = Skill.fetchRequest()
        request.predicate = NSPredicate(format: "name == %@ AND section == %@", skillName, section)
        
        do {
            let allSkillInstances = try skillContext.fetch(request)
            var uniqueAthletes = Set<NSManagedObjectID>()
            
            for skillInstance in allSkillInstances {
                if let athletes = skillInstance.athletes {
                    for athlete in athletes {
                        if let athleteObj = athlete as? Athlete {
                            uniqueAthletes.insert(athleteObj.objectID)
                        }
                    }
                }
            }
            
            return uniqueAthletes.count
        } catch {
            print("Failed to fetch skill instances: \(error)")
            return 0
        }
    }

#Preview {
    SkillAssignmentView(skill: {
        let context = PersistenceController.shared.container.viewContext
        let skill = Skill(context: context)
        skill.id = UUID()
        skill.name = "Back Handspring"
        skill.difficulty = "Intermediate"
        return skill
    }())
    .environmentObject(SkillViewModel())
    .environmentObject(StuntGroupViewModel())
}
}
