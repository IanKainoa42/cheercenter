import SwiftUI

struct SkillRowView: View {
    // MARK: - Types

    enum SelectionMode {
        case none
        case single // e.g. Add immediate or single choice
        case multi  // Multiple selection with checkmarks
    }

    let skill: OfficialSkill
    let onTap: () -> Void
    let isSelected: Bool
    let isInRoutine: Bool
    let selectionMode: SelectionMode

    // For single mode specific UI
    let showAddIcon: Bool

    init(
        skill: OfficialSkill,
        onTap: @escaping () -> Void,
        isSelected: Bool = false,
        isInRoutine: Bool = false,
        selectionMode: SelectionMode = .none,
        showAddIcon: Bool = false
    ) {
        self.skill = skill
        self.onTap = onTap
        self.isSelected = isSelected
        self.isInRoutine = isInRoutine
        self.selectionMode = selectionMode
        self.showAddIcon = showAddIcon
    }

    // Legacy initializer to keep compatibility
    init(
        skill: OfficialSkill,
        onTap: @escaping () -> Void,
        isSelected: Bool = false,
        isInRoutine: Bool = false,
        isSelectable: Bool
    ) {
        self.skill = skill
        self.onTap = onTap
        self.isSelected = isSelected
        self.isInRoutine = isInRoutine
        self.selectionMode = isSelectable ? .multi : .none
        self.showAddIcon = false
    }

    var body: some View {
        Button(action: onTap) {
            HStack(alignment: .top, spacing: 12) {
                // Selection indicator for multi mode
                if selectionMode == .multi {
                    ZStack {
                        if isSelected {
                            Circle()
                                .fill(AppConfiguration.Colors.primary)
                                .frame(width: 24, height: 24)

                            Image(systemName: "checkmark")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(.white)
                        } else {
                            Circle()
                                .strokeBorder(AppConfiguration.Colors.secondaryText.opacity(0.3), lineWidth: 2)
                                .frame(width: 24, height: 24)
                        }
                    }
                    .frame(width: 24, height: 24)
                }

                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .top, spacing: 8) {
                        Text(skill.name)
                            .font(.body)
                            .fontWeight(selectionMode == .multi && isSelected ? .semibold : .medium)
                            .foregroundColor(selectionMode == .multi && isSelected ? AppConfiguration.Colors.text : AppConfiguration.Colors.text)
                            .multilineTextAlignment(.leading)
                    }

                    HStack(spacing: 8) {
                        DifficultyBadge(difficulty: skill.difficulty)

                        if isInRoutine {
                            Text("IN ROUTINE")
                                .font(.caption2)
                                .fontWeight(.bold)
                                .padding(.horizontal, 4)
                                .padding(.vertical, 2)
                                .background(AppConfiguration.Colors.success)
                                .foregroundColor(.white)
                                .cornerRadius(AppConfiguration.UI.smallCornerRadius)
                        }

                        if skill.isSequence {
                            Label("Sequence", systemImage: "link")
                                .font(.caption2)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(AppConfiguration.Colors.secondaryText.opacity(0.1))
                                .cornerRadius(AppConfiguration.UI.smallCornerRadius / 2)
                        }
                    }

                    if skill.isSequence, let sequenceSkills = skill.sequenceSkills {
                        Text("Sequence: \(sequenceSkills)")
                            .font(.caption)
                            .foregroundColor(AppConfiguration.Colors.warning)
                            .italic()
                    }

                    if selectionMode == .none && !showAddIcon {
                        SkillTypeBadge(type: skill.category)
                            .padding(.top, 2)
                    }
                }

                Spacer()

                if showAddIcon {
                    Image(systemName: "plus.circle.fill")
                        .foregroundColor(AppConfiguration.Colors.primary)
                        .imageScale(.large)
                }
            }
            .padding(selectionMode == .multi ? AppConfiguration.UI.cardPadding : EdgeInsets(top: 8, leading: 0, bottom: 8, trailing: 0))
            .background(
                Group {
                    if selectionMode == .multi {
                        RoundedRectangle(cornerRadius: AppConfiguration.UI.mediumCornerRadius)
                            .fill(isSelected ? AppConfiguration.Colors.primary.opacity(0.1) : AppConfiguration.Colors.secondaryBackground)
                    } else {
                        Color.clear
                    }
                }
            )
            .overlay(
                Group {
                    if selectionMode == .multi {
                        RoundedRectangle(cornerRadius: AppConfiguration.UI.mediumCornerRadius)
                            .stroke(isSelected ? AppConfiguration.Colors.primary : Color.clear, lineWidth: 2)
                    }
                }
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Select \(skill.name), \(skill.difficulty)")
    }
}
