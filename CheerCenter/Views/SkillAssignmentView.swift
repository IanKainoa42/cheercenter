import SwiftUI
import CoreData

struct SkillAssignmentView: View {
    let skill: Skill
    @EnvironmentObject var skillViewModel: SkillViewModel
    @EnvironmentObject var stuntGroupViewModel: StuntGroupViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    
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
        // Check if this is a stunt or toss skill and redirect to stunt group assignment
        if skillViewModel.isStuntSkill(skill.name ?? "") || skillViewModel.isTossSkill(skill.name ?? "") {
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
                        .background(Color(UIColor.systemGray5))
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
                .background(Color(UIColor.systemGray6))
                .cornerRadius(12)
                .padding(.horizontal)
                
                // Athletes List
                if athletes.isEmpty {
                    VStack(spacing: 24) {
                        Image(systemName: "person.3")
                            .font(.system(size: 64))
                            .foregroundColor(.secondary.opacity(0.7))

                        VStack(spacing: 8) {
                            Text("No athletes available")
                                .font(.title2)
                                .fontWeight(.semibold)
                                .foregroundColor(.primary)

                            Text("Add athletes to the team first before assigning them to skills")
                                .font(.body)
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 32)
                        }
                    }
                    .padding(.vertical, 48)
                    .padding(.horizontal)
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
                                    skillViewModel.unassignAthlete(athlete, from: skill, context: viewContext)
                                } else {
                                    skillViewModel.assignAthlete(athlete, to: skill, context: viewContext)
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
        return skill.athletes?.count ?? 0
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
