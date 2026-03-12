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

    // MARK: - Computed Properties

    private var nameWeight: Font.Weight {
        (selectionMode == .multi && isSelected) ? .semibold : .medium
    }

    private var rowPadding: EdgeInsets {
        selectionMode == .multi
            ? EdgeInsets(top: AppConfiguration.UI.cardPadding, leading: AppConfiguration.UI.cardPadding, bottom: AppConfiguration.UI.cardPadding, trailing: AppConfiguration.UI.cardPadding)
            : EdgeInsets(top: 8, leading: 0, bottom: 8, trailing: 0)
    }

    private var backgroundFill: Color {
        isSelected ? AppConfiguration.Colors.primary.opacity(0.1) : AppConfiguration.Colors.secondaryBackground
    }

    private var borderColor: Color {
        isSelected ? AppConfiguration.Colors.primary : Color.clear
    }

    // MARK: - Subviews

    @ViewBuilder
    private var selectionIndicator: some View {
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
    }

    @ViewBuilder
    private var inRoutineBadge: some View {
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
    }

    @ViewBuilder
    private var sequenceBadge: some View {
        if skill.isSequence {
            Label("Sequence", systemImage: "link")
                .font(.caption2)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(AppConfiguration.Colors.secondaryText.opacity(0.1))
                .cornerRadius(AppConfiguration.UI.smallCornerRadius / 2)
        }
    }

    @ViewBuilder
    private var sequenceDetails: some View {
        if skill.isSequence, let sequenceSkills = skill.sequenceSkills {
            Text("Sequence: \(sequenceSkills)")
                .font(.caption)
                .foregroundColor(AppConfiguration.Colors.warning)
                .italic()
        }
    }

    @ViewBuilder
    private var skillTypeBadgeView: some View {
        if selectionMode == .none && !showAddIcon {
            SkillTypeBadge(type: skill.category)
                .padding(.top, 2)
        }
    }

    @ViewBuilder
    private var addIcon: some View {
        if showAddIcon {
            Image(systemName: "plus.circle.fill")
                .foregroundColor(AppConfiguration.Colors.primary)
                .imageScale(.large)
        }
    }

    @ViewBuilder
    private var rowBackground: some View {
        if selectionMode == .multi {
            RoundedRectangle(cornerRadius: AppConfiguration.UI.mediumCornerRadius)
                .fill(backgroundFill)
        } else {
            Color.clear
        }
    }

    @ViewBuilder
    private var rowOverlay: some View {
        if selectionMode == .multi {
            RoundedRectangle(cornerRadius: AppConfiguration.UI.mediumCornerRadius)
                .stroke(borderColor, lineWidth: 2)
        }
    }

    var body: some View {
        Button(action: onTap) {
            HStack(alignment: .top, spacing: 12) {
                selectionIndicator

                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .top, spacing: 8) {
                        Text(skill.name)
                            .font(.body)
                            .fontWeight(nameWeight)
                            .foregroundColor(AppConfiguration.Colors.text)
                            .multilineTextAlignment(.leading)
                    }

                    HStack(spacing: 8) {
                        DifficultyBadge(difficulty: skill.difficulty)
                        inRoutineBadge
                        sequenceBadge
                    }

                    sequenceDetails
                    skillTypeBadgeView
                }

                Spacer()
                addIcon
            }
            .padding(rowPadding)
            .background(rowBackground)
            .overlay(rowOverlay)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Select \(skill.name), \(skill.difficulty)")
    }
}
