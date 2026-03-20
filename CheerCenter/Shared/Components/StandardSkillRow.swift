//
//  StandardSkillRow.swift
//  CheerCenter
//
//  Created for architectural standardization.
//

import CoreData
import SwiftUI

/// A standardized, flexible row component for displaying a Skill.
/// Supports selection, expansion, exclusion, and custom details.
/// Designed to unify `SkillRow`, `UnifiedSelectableSkillRow`, and `UnifiedSkillRowView`.
struct StandardSkillRow: View {
    let skill: Skill

    // MARK: - Configuration

    /// Whether the row is selected.
    var isSelected: Bool = false

    /// The selection mode determines the style of the selection indicator.
    var selectionMode: SelectionMode = .none

    /// Whether the row is expanded (shows chevron down instead of right).
    var isExpanded: Bool = false

    /// Whether to show the expansion chevron.
    var showExpansionIndicator: Bool = false

    /// Whether the skill is excluded (e.g. athlete out), applying strikethrough.
    var isExcluded: Bool = false

    /// Custom text to display below the skill name (e.g. "1 athlete", "2 groups").
    var assignmentText: String? = nil

    /// Whether to show the difficulty badge.
    var showDifficulty: Bool = true

    // MARK: - Actions

    /// Action to trigger when the selection indicator or row (depending on mode) is tapped.
    var onToggleSelection: (() -> Void)? = nil

    /// Action to trigger when the expansion indicator is tapped.
    var onToggleExpansion: (() -> Void)? = nil

    /// Action to trigger when the row content is tapped (if different from selection).
    var onTap: (() -> Void)? = nil

    // MARK: - Enums

    enum SelectionMode {
        case none
        case single
        case multi
    }

    var body: some View {
        HStack(spacing: 12) {
            // 1. Expansion Indicator (Leading)
            if showExpansionIndicator {
                Button(action: { onToggleExpansion?() }) {
                    Image(systemName: isExpanded ? "chevron.down" : "chevron.right")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .frame(minWidth: 44, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(isExpanded ? "Collapse \(skill.name ?? "skill")" : "Expand \(skill.name ?? "skill")")
            }

            // 2. Selection Indicator (Leading)
            if selectionMode != .none {
                Button(action: { onToggleSelection?() }) {
                    selectionIcon
                        .font(.title3)
                        .foregroundColor(selectionColor)
                        .frame(minWidth: 44, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(isSelected ? "Deselect \(skill.name ?? "skill")" : "Select \(skill.name ?? "skill")")
            }

            // 3. Content
            contentView

            Spacer()
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 4)
        .contentShape(Rectangle())
        .onTapGesture {
            if let onTap = onTap {
                onTap()
            } else if let onToggleSelection = onToggleSelection {
                onToggleSelection()
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityHint(onTap != nil ? "Double tap to view details" : "Double tap to toggle selection")
        .accessibilityAddTraits(accessibilityTraits)
    }

    private var contentView: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .center, spacing: 8) {
                Text(skill.name ?? "Unnamed Skill")
                    .font(.headline)
                    .foregroundColor(isExcluded ? .secondary : .primary)
                    .strikethrough(isExcluded)
                    .lineLimit(1)
                    .truncationMode(.tail)
            }

            if showDifficulty || assignmentText != nil {
                HStack(spacing: 8) {
                    if showDifficulty, let difficulty = skill.difficulty, !difficulty.isEmpty {
                        DifficultyBadge(difficulty: difficulty)
                    }

                    if let assignmentText = assignmentText {
                        Text(assignmentText)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }

            if isExcluded {
                Text("Athlete out")
                    .font(.caption2)
                    .foregroundColor(AppConfiguration.Colors.warning)
            }
        }
    }

    private var selectionIcon: Image {
        switch selectionMode {
        case .single:
            // Single selection implies a radio-like behavior or just a checkmark if selected.
            // Using circle/checkmark.circle ensures consistency with multi-select visuals
            // but functionally distinct by usage.
            return Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
        case .multi:
            return Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
        case .none:
            return Image(systemName: "circle") // Should not be reached
        }
    }

    private var selectionColor: Color {
        if isExcluded { return .secondary }
        return isSelected ? AppConfiguration.Colors.primary : .gray
    }

    // MARK: - Accessibility

    private var accessibilityLabel: String {
        var label = skill.name ?? "Unknown Skill"
        if isExcluded { label += ", Excluded" }
        if let difficulty = skill.difficulty { label += ", \(difficulty)" }
        if let assignment = assignmentText { label += ", \(assignment)" }
        return label
    }

    private var accessibilityTraits: AccessibilityTraits {
        var traits: AccessibilityTraits = [.isButton]
        if isSelected { _ = traits.insert(.isSelected) }
        return traits
    }
}
