import SwiftUI

struct SkillsListView: View {
    let currentTeamLevel: Int
    let filteredSkills: [OfficialSkill]
    let isLoadingSkills: Bool
    @Binding var selectedSkill: OfficialSkill?

    var body: some View {
        Group {
            if isLoadingSkills {
                loadingView
            } else {
                skillsList
            }
        }
    }

    private var loadingView: some View {
        LoadingStateView(
            message: NSLocalizedString(
                "Loading Level \(currentTeamLevel) skills...",
                comment: "Loading message for skills"
            ),
            scale: AppConfiguration.UI.progressViewScale
        )
    }

    private var emptyStateView: some View {
        ListEmptyStateView(
            systemImage: "exclamationmark.triangle",
            title: NSLocalizedString(
                "No Level \(currentTeamLevel) skills available",
                comment: "No skills available message"
            ),
            message: NSLocalizedString(
                "Try adjusting your search or category filter",
                comment: "Suggestion for no skills found"
            )
        )
    }

    @ViewBuilder
    private var skillsList: some View {
        if filteredSkills.isEmpty {
            emptyStateView
        } else {
            List {
                ForEach(filteredSkills) { officialSkill in
                    SkillRowView(
                        skill: officialSkill,
                        onTap: {
                            selectedSkill = officialSkill
                        },
                        isSelected: selectedSkill?.name == officialSkill.name
                            && selectedSkill?.difficulty == officialSkill.difficulty,
                        isInRoutine: false,
                        selectionMode: .none
                    )
                    .listRowBackground(
                        (selectedSkill?.name == officialSkill.name
                            && selectedSkill?.difficulty == officialSkill.difficulty)
                            ? AppConfiguration.Colors.primary.opacity(0.1)
                            : Color.clear
                    )
                }
            }
            .listStyle(PlainListStyle())
        }
    }
}

#Preview {
    SkillsListView(
        currentTeamLevel: 1,
        filteredSkills: [],
        isLoadingSkills: false,
        selectedSkill: .constant(nil)
    )
}
