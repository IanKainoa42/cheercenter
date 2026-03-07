import SwiftUI

struct RoutineDifficultyCategoryCard: View {
    @Binding var category: RoutineDifficultyCategoryPlan
    let forcePersistence: () -> Void
    let teamLevel: Int

    private var skillGroupCategoryTypes: Set<RoutineDifficultyCategoryType> {
        [.stunts, .tosses, .pyramid, .standingTumbling, .runningTumbling, .jumps]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            categoryHeader

            if category.participationDriver != nil {
                DifficultyParticipationDriverView(
                    driver: Binding(
                        get: {
                            category.participationDriver ?? DifficultyParticipationDriver(label: "")
                        },
                        set: { newValue in
                            var updatedCategory = category
                            updatedCategory.participationDriver = newValue
                            category = updatedCategory
                        }
                    ),
                    accentColor: category.type.accentColor,
                    categoryType: category.type,
                    teamLevel: teamLevel
                )
            }

            if skillGroupCategoryTypes.contains(category.type) {
                SkillGroupListView(
                    category: $category, teamLevel: teamLevel, forcePersistence: forcePersistence)
            } else {
                SkillSlotListView(category: $category, teamLevel: teamLevel)
            }

            notesField
        }
        .padding(AppConfiguration.UI.mediumPadding)
        .background(
            RoundedRectangle(cornerRadius: AppConfiguration.UI.mediumCornerRadius, style: .continuous)
                .fill(Color(UIColor.secondarySystemBackground))
        )
    }

    // MARK: - Private Subviews

    private var categoryHeader: some View {
        HStack(alignment: .center, spacing: 10) {
            Circle()
                .fill(category.type.accentColor.opacity(0.18))
                .frame(width: 34, height: 34)
                .overlay(
                    Image(systemName: category.type.iconName)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(category.type.accentColor)
                )

            VStack(alignment: .leading, spacing: 2) {
                Text(category.type.displayName)
                    .font(.subheadline.weight(.semibold))
                Text(category.overview)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var notesField: some View {
        TextField(
            "Add notes (counts, formations, etc.)",
            text: $category.notes
        )
        .textFieldStyle(.roundedBorder)
        .font(.caption)
    }
}

// MARK: - Skill List Views

private struct SkillGroupListView: View {
    @Binding var category: RoutineDifficultyCategoryPlan
    let teamLevel: Int
    let forcePersistence: () -> Void

    var body: some View {
        VStack(spacing: 8) {
            ForEach(category.skillGroups) { skillGroup in
                SkillGroupRow(
                    skillGroup: Binding(
                        get: {
                            category.skillGroups.first { $0.id == skillGroup.id }
                                ?? skillGroup
                        },
                        set: { newValue in
                            if let index = category.skillGroups.firstIndex(where: {
                                $0.id == newValue.id
                            }) {
                                category.skillGroups[index] = newValue
                            }
                        }
                    ),
                    accentColor: category.type.accentColor,
                    categoryType: category.type,
                    teamLevel: teamLevel
                )
            }

            Button(action: addSkillGroup) {
                Label("Add Skill", systemImage: "plus.circle")
                    .font(.subheadline)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
        }
    }

    private func addSkillGroup() {
        category.skillGroups.append(SkillGroupEntry(skillName: "", participantCount: 1))  // Default to 1 to make it a valid work item
        forcePersistence()  // Explicitly trigger a save
    }
}

private struct SkillSlotListView: View {
    @Binding var category: RoutineDifficultyCategoryPlan
    let teamLevel: Int

    var body: some View {
        VStack(spacing: 8) {
            ForEach(category.skillSlots) { slot in
                DifficultySkillSlotRow(
                    slot: Binding(
                        get: {
                            category.skillSlots.first { $0.id == slot.id } ?? slot
                        },
                        set: { newValue in
                            if let index = category.skillSlots.firstIndex(where: {
                                $0.id == newValue.id
                            }) {
                                category.skillSlots[index] = newValue
                            }
                        }
                    ),
                    accentColor: category.type.accentColor,
                    categoryType: category.type,
                    teamLevel: teamLevel
                )
            }
        }
    }
}
