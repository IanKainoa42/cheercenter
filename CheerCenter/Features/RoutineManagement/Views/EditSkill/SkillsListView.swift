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
        VStack(spacing: AppConfiguration.UI.mediumPadding) {
            ProgressView()
                .scaleEffect(AppConfiguration.UI.progressViewScale)

            Text(
                NSLocalizedString(
                    "Loading Level \(currentTeamLevel) skills...",
                    comment: "Loading message for skills")
            )
            .font(.subheadline)
            .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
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
                    ? Color.blue.opacity(0.1)
                    : Color.clear
            )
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
