import CoreData
import SwiftUI

struct MultiSkillAssignmentView: View {
    let skills: [Skill]
    @EnvironmentObject var skillViewModel: SkillViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext

    @State private var selectedAthletes: Set<Athlete> = []
    @State private var isAssigning = false

    @FetchRequest private var athletes: FetchedResults<Athlete>

    init(skills: [Skill]) {
        self.skills = skills

        // Get the team from the first skill
        let team = skills.first?.routine?.team

        // Fetch athletes for the team
        guard !TestConfig.isRunningTests else {
            self._athletes = FetchRequest(
                sortDescriptors: [],
                predicate: NSPredicate(value: false)
            )
            return
        }
        self._athletes = CoreDataRequestBuilder.createAthleteFetchRequest(for: team)
    }

    // Handle both individual skills (athlete assignment) and stunt/toss skills (stunt group assignment)
    private var hasSkills: Bool { !skills.isEmpty }

    private var hasStuntSkills: Bool {
        skills.contains { skill in
            skillViewModel.isStuntOrTossSkill(skill)
        }
    }

    private var hasIndividualSkills: Bool {
        skills.contains { skill in
            !skillViewModel.isStuntOrTossSkill(skill)
        }
    }

    private var assignmentDescriptionText: String {
        if hasStuntSkills && hasIndividualSkills {
            return "Mixed skills: stunt/toss skills will be ignored, individual skills will be assigned to athletes"
        } else if hasStuntSkills {
            return "Group skills selected"
        } else {
            return "Individual skills will be assigned to athletes"
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: AppConfiguration.UI.mediumPadding) {
                // Skills Summary
                VStack(alignment: .leading, spacing: AppConfiguration.UI.smallPadding) {
                    Text("Assigning \(skills.count) Skills")
                        .font(.headline)

                    Text(assignmentDescriptionText)
                        .font(.caption)
                        .foregroundColor(AppConfiguration.Colors.primary)
                }
                .padding()
                .background(Color.gray.opacity(0.1))
                .cornerRadius(AppConfiguration.UI.mediumCornerRadius)

                // Athlete Selection Section
                if hasIndividualSkills {
                    AthleteSelectionSection(
                        skills: skills,
                        athletes: Array(athletes),
                        selectedAthletes: $selectedAthletes
                    )
                } else if hasStuntSkills {
                    CompactEmptyStateView(
                        message: "Group skills must be assigned individually. They cannot be bulk-assigned athletes.",
                        systemImage: "person.3.fill",
                        style: .card
                    )
                }

                // Validation message
                if hasIndividualSkills && selectedAthletes.isEmpty {
                    HStack(spacing: 8) {
                        Image(systemName: "exclamationmark.circle.fill")
                            .foregroundColor(.orange)
                        Text("Please select at least one athlete to assign skills")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding()
                    .background(Color.orange.opacity(0.1))
                    .cornerRadius(AppConfiguration.UI.smallCornerRadius)
                }

                Spacer()
            }
            .padding()
            .navigationTitle("Assign Multiple Skills")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .safeAreaInset(edge: .bottom) {
                ActionButtonView(
                    title: hasIndividualSkills ? (selectedAthletes.isEmpty ? "Assign Skills" : "Assign to \(selectedAthletes.count) Athlete\(selectedAthletes.count == 1 ? "" : "s")") : "Done",
                    action: performAssignment,
                    style: .primary,
                    isLoading: isAssigning,
                    isDisabled: (hasIndividualSkills && selectedAthletes.isEmpty) || isAssigning
                )
                .padding(.horizontal)
                .padding(.bottom, AppConfiguration.UI.smallPadding)
            }
        }
        .interactiveDismissDisabled(isAssigning || (!selectedAthletes.isEmpty && hasIndividualSkills))
    }

    private func performAssignment() {
        if !hasIndividualSkills {
            dismiss()
            return
        }

        isAssigning = true

        Task {
            await MainActor.run {
                if !selectedAthletes.isEmpty {
                    let selectedAthleteObjects = Array(selectedAthletes)
                    skillViewModel.bulkAssignAthletes(
                        selectedAthleteObjects, to: skills, context: viewContext)
                }

                isAssigning = false
                dismiss()
            }
        }
    }
}
