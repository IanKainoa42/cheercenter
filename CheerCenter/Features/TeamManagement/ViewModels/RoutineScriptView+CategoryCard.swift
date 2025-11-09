import SwiftUI

struct RoutineDifficultyCategoryCard: View {
    @Binding var category: RoutineDifficultyCategoryPlan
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
                        get: { category.participationDriver ?? DifficultyParticipationDriver(label: "") },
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
                SkillGroupListView(category: $category, teamLevel: teamLevel)
            } else {
                SkillSlotListView(category: $category, teamLevel: teamLevel)
            }

            notesField
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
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
            text: Binding(
                get: { category.notes },
                set: { newValue in
                    var updatedCategory = category
                    updatedCategory.notes = newValue
                    category = updatedCategory
                }
            )
        )
        .textFieldStyle(.roundedBorder)
        .font(.caption)
    }
}

// MARK: - Skill List Views

private struct SkillGroupListView: View {
    @Binding var category: RoutineDifficultyCategoryPlan
    let teamLevel: Int

    var body: some View {
        VStack(spacing: 8) {
            ForEach(category.skillGroups) { skillGroup in
                SkillGroupRow(
                    skillGroup: Binding(
                        get: { 
                            category.skillGroups.first(where: { $0.id == skillGroup.id }) ?? skillGroup
                        },
                        set: { newValue in
                            var updatedCategory = category
                            if let index = updatedCategory.skillGroups.firstIndex(where: { $0.id == skillGroup.id }) {
                                updatedCategory.skillGroups[index] = newValue
                                category = updatedCategory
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
        var updatedCategory = category
        updatedCategory.skillGroups.append(SkillGroupEntry(skillName: "", groupCount: 0))
        category = updatedCategory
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
                            category.skillSlots.first(where: { $0.id == slot.id }) ?? slot
                        },
                        set: { newValue in
                            var updatedCategory = category
                            if let index = updatedCategory.skillSlots.firstIndex(where: { $0.id == slot.id }) {
                                updatedCategory.skillSlots[index] = newValue
                                category = updatedCategory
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