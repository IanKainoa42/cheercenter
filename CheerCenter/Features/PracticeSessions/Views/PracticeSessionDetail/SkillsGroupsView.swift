import CoreData
import SwiftUI

struct SkillsGroupsView: View {
    let groupedSkills: [(name: String, skills: [Skill])]
    let performances: (Skill) -> [SkillPerformance]
    let saveAction: () -> Void
    @Binding var selectedSkillForAssignment: Skill?
    @Binding var showingAssignmentSheet: Bool

    var body: some View {
        LazyVStack(spacing: 16) {
            ForEach(groupedSkills, id: \.name) { group in
                VStack(alignment: .leading, spacing: 12) {
                    Text(group.name)
                        .font(.title3.weight(.semibold))
                        .frame(maxWidth: .infinity, alignment: .leading)

                    LazyVStack(spacing: 8) {
                        ForEach(group.skills, id: \.objectID) { skill in
                            SkillPerformanceEditor(
                                skill: skill,
                                performances: performances(skill),
                                saveAction: saveAction,
                                openAssignment: {
                                    // Setting selectedSkillForAssignment
                                    selectedSkillForAssignment = skill
                                    // selectedSkillForAssignment updated
                                    showingAssignmentSheet = true
                                }
                            )
                        }
                    }
                }
                .padding()
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Color(.secondarySystemBackground))
                )
            }
        }
    }
}
