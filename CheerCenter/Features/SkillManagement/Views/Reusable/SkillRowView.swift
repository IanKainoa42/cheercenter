import SwiftUI

struct SkillRowView: View {
    let skill: OfficialSkill
    let onTap: () -> Void
    let isSelected: Bool
    let isInRoutine: Bool
    let isSelectable: Bool

    init(
        skill: OfficialSkill, onTap: @escaping () -> Void, isSelected: Bool = false,
        isInRoutine: Bool = false, isSelectable: Bool = true
    ) {
        self.skill = skill
        self.onTap = onTap
        self.isSelected = isSelected
        self.isInRoutine = isInRoutine
        self.isSelectable = isSelectable
    }

    var body: some View {
        Button(action: onTap) {
            HStack(alignment: .top, spacing: AppConfiguration.UI.mediumPadding) {
                // Selection indicator
                if isSelectable {
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .foregroundColor(isSelected ? AppConfiguration.Colors.primary : .gray)
                        .imageScale(.large)
                        .frame(width: 24, height: 24)
                }

                VStack(alignment: .leading, spacing: AppConfiguration.UI.smallPadding) {
                    HStack {
                        HStack(spacing: AppConfiguration.UI.smallPadding) {
                            Text(skill.name)
                                .font(.headline)
                                .foregroundColor(isSelected ? AppConfiguration.Colors.primary : AppConfiguration.Colors.text)
                                .multilineTextAlignment(.leading)

                            if isInRoutine {
                                Text("IN ROUTINE")
                                    .font(.caption2)
                                    .fontWeight(.bold)
                                    .padding(.horizontal, AppConfiguration.UI.smallPadding)
                                    .padding(.vertical, AppConfiguration.UI.smallPadding / 4)
                                    .background(AppConfiguration.Colors.success)
                                    .foregroundColor(.white)
                                    .cornerRadius(AppConfiguration.UI.smallCornerRadius / 2)
                            }
                        }

                        Spacer()

                        DifficultyBadge(difficulty: skill.difficulty)
                    }

                    if skill.isSequence, let sequenceSkills = skill.sequenceSkills {
                        Text("Sequence: \(sequenceSkills)")
                            .font(.caption)
                            .foregroundColor(AppConfiguration.Colors.warning)
                            .italic()
                    }

                    SkillTypeBadge(type: skill.category)
                }

                Spacer()
            }
            .padding(.vertical, AppConfiguration.UI.smallPadding)
            .padding(.horizontal, AppConfiguration.UI.cardPadding)
            .background(
                RoundedRectangle(cornerRadius: AppConfiguration.UI.cardCornerRadius)
                    .fill(isSelected ? AppConfiguration.Colors.primary.opacity(0.1) : Color.clear)
                    .overlay(
                        RoundedRectangle(cornerRadius: AppConfiguration.UI.mediumCornerRadius)
                            .stroke(
                                isSelected ? AppConfiguration.Colors.primary : AppConfiguration.Colors.border,
                                lineWidth: isSelected ? 2 : 1)
                    )
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
}
