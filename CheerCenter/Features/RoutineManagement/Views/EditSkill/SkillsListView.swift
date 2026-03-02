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
            } else if filteredSkills.isEmpty {
                emptyStateView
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
        VStack(spacing: AppConfiguration.UI.mediumPadding) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 60))
                .foregroundColor(.secondary)

            Text(
                NSLocalizedString(
                    "No Level \(currentTeamLevel) skills available",
                    comment: "No skills available message")
            )
            .font(.title2)
            .foregroundColor(.secondary)

            Text(
                NSLocalizedString(
                    "Try adjusting your search or category filter",
                    comment: "Suggestion for no skills found")
            )
            .font(.body)
            .foregroundColor(.secondary)
            .multilineTextAlignment(.center)
        }
        .padding(AppConfiguration.UI.cardPadding)
    }

    private var skillsList: some View {
        List(filteredSkills) { officialSkill in
            SkillRowView(skill: officialSkill) {
                selectedSkill = officialSkill
            }
        }
        .listStyle(PlainListStyle())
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
