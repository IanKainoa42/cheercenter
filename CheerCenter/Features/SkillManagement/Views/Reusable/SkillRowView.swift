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
                        .foregroundColor(isSelected ? .blue : .gray)
                        .imageScale(.large)
                        .frame(width: 24, height: 24)
                }

                VStack(alignment: .leading, spacing: AppConfiguration.UI.smallPadding) {
                    HStack {
                        HStack(spacing: AppConfiguration.UI.smallPadding) {
                            Text(skill.name)
                                .font(.headline)
                                .foregroundColor(isSelected ? .blue : .primary)
                                .multilineTextAlignment(.leading)

                            if isInRoutine {
                                Text("IN ROUTINE")
                                    .font(.caption2)
                                    .fontWeight(.bold)
                                    .padding(.horizontal, AppConfiguration.UI.smallPadding)
                                    .padding(.vertical, AppConfiguration.UI.smallPadding / 4)
                                    .background(Color.green)
                                    .foregroundColor(.white)
                                    .cornerRadius(AppConfiguration.UI.smallCornerRadius / 2)
                            }
                        }

                        Spacer()

                        Text(skill.difficulty)
                            .font(.caption)
                            .padding(.horizontal, AppConfiguration.UI.smallPadding)
                            .padding(.vertical, AppConfiguration.UI.smallPadding / 2)
                            .background(difficultyColor)
                            .foregroundColor(.white)
                            .cornerRadius(AppConfiguration.UI.smallCornerRadius)
                    }

                    if skill.isSequence, let sequenceSkills = skill.sequenceSkills {
                        Text("Sequence: \(sequenceSkills)")
                            .font(.caption)
                            .foregroundColor(.orange)
                            .italic()
                    }

                    SkillTypeBadge(type: skill.category)
                }

                Spacer()
            }
            .padding(.vertical, AppConfiguration.UI.smallPadding)
            .padding(.horizontal, AppConfiguration.UI.cardPadding)
            .background(
                RoundedRectangle(cornerRadius: AppConfiguration.UI.mediumCornerRadius)
                    .fill(isSelected ? Color.blue.opacity(0.1) : Color.clear)
                    .overlay(
                        RoundedRectangle(cornerRadius: AppConfiguration.UI.mediumCornerRadius)
                            .stroke(
                                isSelected ? Color.blue : Color.gray.opacity(0.3),
                                lineWidth: isSelected ? 2 : 1)
                    )
            )
        }
        .buttonStyle(PlainButtonStyle())
    }

    private var difficultyColor: Color {
        DifficultyColorHelper.color(for: skill)
    }
}
