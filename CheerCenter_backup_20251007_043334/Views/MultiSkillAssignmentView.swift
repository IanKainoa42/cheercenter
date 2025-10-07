import SwiftUI
import CoreData

struct MultiSkillAssignmentView: View {
    let skills: [Skill]
    @EnvironmentObject var skillViewModel: SkillViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext

    @State private var selectedAthletes: Set<NSManagedObjectID> = []
    @State private var isAssigning = false

    // Performance optimization: debounce UI updates
    private let uiDebouncer = Debouncer.shared

    @FetchRequest private var athletes: FetchedResults<Athlete>

    init(skills: [Skill]) {
        self.skills = skills

        // Get the team from the first skill
        let team = skills.first?.routine?.team

        // Fetch athletes for the team
        self._athletes = CoreDataRequestBuilder.createAthleteFetchRequest(for: team)
    }

    // Handle both individual skills (athlete assignment) and stunt/toss skills (stunt group assignment)
    private var hasSkills: Bool { !skills.isEmpty }
    
    private var hasStuntSkills: Bool {
        skills.contains { skill in
            skillViewModel.isStuntSkill(skill.name ?? "") || skillViewModel.isTossSkill(skill.name ?? "")
        }
    }
    
    private var hasIndividualSkills: Bool {
        skills.contains { skill in
            !skillViewModel.isStuntSkill(skill.name ?? "") && !skillViewModel.isTossSkill(skill.name ?? "")
        }
    }
    
    private var assignmentDescriptionText: String {
        if hasStuntSkills && hasIndividualSkills {
            return "Mixed skills: stunt/toss skills need stunt groups, individual skills need athletes"
        } else if hasStuntSkills {
            return "Stunt/toss skills will be assigned to stunt groups"
        } else {
            return "Individual skills will be assigned to athletes"
        }
    }

    var body: some View {
        NavigationView {
            VStack(spacing: 16) {
                // Skills Summary
                VStack(alignment: .leading, spacing: 8) {
                    Text("Assigning \(skills.count) Skills")
                        .font(.headline)

                    Text(assignmentDescriptionText)
                        .font(.caption)
                        .foregroundColor(.blue)
                }
                .padding()
                .background(Color.gray.opacity(0.1))
                .cornerRadius(10)

                // Athlete Selection Section
                if hasSkills {
                    AthleteSelectionSection(
                        skills: skills,
                        athletes: Array(athletes),
                        selectedAthletes: $selectedAthletes
                    )
                }

                Spacer()

                // Assignment Button
                Button(action: performAssignment) {
                    HStack {
                        if isAssigning {
                            ProgressView()
                                .scaleEffect(0.8)
                        }
                        Text("Assign Skills")
                    }
                }
                .disabled(
                    selectedAthletes.isEmpty || isAssigning
                )
                .buttonStyle(.borderedProminent)
                .padding()
            }
            .navigationTitle("Assign Multiple Skills")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }

    private func performAssignment() {
        isAssigning = true

        Task {
            await MainActor.run {
                if !selectedAthletes.isEmpty {
                    let selectedAthleteObjects = selectedAthletes.compactMap { athleteID in
                        viewContext.object(with: athleteID) as? Athlete
                    }
                    skillViewModel.bulkAssignAthletes(selectedAthleteObjects, to: skills, context: viewContext)
                }

                isAssigning = false
                dismiss()
            }
        }
    }
}
