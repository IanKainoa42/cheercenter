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
            ForEach(groupedSkills, id: \.name as! KeyPath<String, String>) { group in
                VStack(alignment: .leading, spacing: 12) {
                    Text(group.name as! String)
                        .font(.title3.weight(.semibold))
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding()
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Color.secondary.opacity(0.1))
                )
            }
        }
    }
}
