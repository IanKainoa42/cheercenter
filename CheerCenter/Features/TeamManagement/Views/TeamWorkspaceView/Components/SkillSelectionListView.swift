import SwiftUI

struct SkillSelectionListView: View {
    let skills: [OfficialSkill]
    @Binding var selectedSkill: OfficialSkill?
    @Binding var buttonRefreshID: UUID

    var body: some View {
        List(skills) { skill in
            SkillRowView(
                skill: skill,
                onTap: {
                    selectedSkill = skill
                    buttonRefreshID = UUID()
                },
                isSelected: selectedSkill?.name == skill.name
                    && selectedSkill?.difficulty == skill.difficulty,
                isInRoutine: false,
                selectionMode: .none
            )
            .listRowBackground(
                (selectedSkill?.name == skill.name
                    && selectedSkill?.difficulty == skill.difficulty)
                    ? AppConfiguration.Colors.primary.opacity(0.1)
                    : Color.clear
            )
        }
        .listStyle(PlainListStyle())
    }
}
