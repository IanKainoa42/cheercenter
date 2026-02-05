//
//  UnifiedSelectableSkillRow.swift
//  CheerCenter
//
//  Created for architectural standardization.
//

import CoreData
import SwiftUI

/// A unified row component for selecting skills, supporting both simple selection (Run-Thru Setup)
/// and detailed selection with expansion (Practice Session Setup).
struct UnifiedSelectableSkillRow: View {
    let skill: Skill
    let isSelected: Bool

    // MARK: - Configuration Flags
    /// Whether the skill is auto-excluded (e.g. due to athlete absence). used in RunThruSetup.
    var isExcluded: Bool = false

    /// Whether to support expanding to show details (stunt groups/athletes). used in AddPracticeSession.
    var showDetails: Bool = false

    // MARK: - Detailed Mode Bindings
    /// Binding for expanded stunt groups (if showDetails is true)
    var expandedStuntGroups: Binding<Set<StuntGroup>>? = nil

    /// Binding for attempted stunt groups (if showDetails is true)
    var attemptedStuntGroups: Binding<Set<StuntGroup>>? = nil

    /// Expansion state for the skill itself
    var isExpanded: Bool = false

    /// Attendance statuses for detail view
    var attendanceStatuses: [Athlete: AttendanceStatus] = [:]

    // MARK: - Actions
    let onToggleSelection: () -> Void
    var onToggleExpansion: (() -> Void)? = nil

    // MARK: - Computed Properties

    private var skillType: SkillType {
        SkillType.type(for: skill)
    }

    private var stuntGroups: [StuntGroup] {
        guard let groupsSet = skill.stuntGroups as? Set<StuntGroup> else { return [] }
        return Array(groupsSet).sorted { ($0.name ?? "") < ($1.name ?? "") }
    }

    private var athletes: [Athlete] {
        guard let athletesSet = skill.athletes as? Set<Athlete> else { return [] }
        return Array(athletesSet).sorted {
            AthleteNameFormatter.fullName(for: $0) < AthleteNameFormatter.fullName(for: $1)
        }
    }

    private var hasChildren: Bool {
        if skillType == .stunting {
            return (skill.stuntGroups?.count ?? 0) > 0
        } else {
            return (skill.athletes?.count ?? 0) > 0
        }
    }

    // MARK: - Body

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            rowContent

            if showDetails && isExpanded {
                expandedContent
            }
        }
    }

    private var rowContent: some View {
        Button(action: {
            if !isExcluded {
                onToggleSelection()
            }
        }) {
            HStack(spacing: 8) {
                // Expansion Chevron (Detailed Mode only)
                if showDetails {
                    if hasChildren {
                        Button(action: { onToggleExpansion?() }) {
                            Image(systemName: isExpanded ? "chevron.down" : "chevron.right")
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .frame(width: 44, height: 44)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    } else {
                        Spacer().frame(width: 44)
                    }
                }

                // Skill Name & Status
                HStack {
                    Text(skill.name ?? "Unknown")
                        .font(.subheadline)
                        .foregroundColor(isExcluded ? .secondary : .primary)
                        .strikethrough(isExcluded)

                    if !showDetails, let difficulty = skill.difficulty, !difficulty.isEmpty {
                         // Optional: Add difficulty badge if space permits or if desired
                    }
                }

                Spacer()

                // Selection Indicator or Excluded Status
                if isExcluded {
                    Text("Athlete out")
                        .font(.caption2)
                        .foregroundColor(.orange)
                } else {
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .foregroundColor(isSelected ? .blue : .secondary)
                        .font(showDetails ? .body : .body) // Adjust size if needed
                        .frame(width: showDetails ? 44 : nil, height: showDetails ? 44 : nil)
                }
            }
            .padding(.vertical, showDetails ? 8 : 6)
            .padding(.horizontal, showDetails ? 4 : 12)
            .background(isExcluded ? Color.orange.opacity(0.1) : Color.clear)
            .cornerRadius(6)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(isExcluded)
    }

    private var expandedContent: some View {
        Group {
            if skillType == .stunting {
                // Show stunt groups
                if let expandedGroupsBinding = expandedStuntGroups,
                   let attemptedGroupsBinding = attemptedStuntGroups {
                    ForEach(stuntGroups, id: \.objectID) { group in
                        ExpandableStuntGroupRowView(
                            stuntGroup: group,
                            isExpanded: expandedGroupsBinding.wrappedValue.contains(group),
                            isSelected: isSelected && attemptedGroupsBinding.wrappedValue.contains(group),
                            onToggleExpansion: {
                                if expandedGroupsBinding.wrappedValue.contains(group) {
                                    expandedGroupsBinding.wrappedValue.remove(group)
                                } else {
                                    expandedGroupsBinding.wrappedValue.insert(group)
                                }
                            },
                            onToggleSelection: {
                                if attemptedGroupsBinding.wrappedValue.contains(group) {
                                    attemptedGroupsBinding.wrappedValue.remove(group)
                                } else {
                                    attemptedGroupsBinding.wrappedValue.insert(group)
                                    // Ensure skill is selected if a group is selected
                                    if !isSelected {
                                        onToggleSelection()
                                    }
                                }
                            }
                        )
                        .padding(.leading, 28)
                    }
                }
            } else {
                // Show athletes directly
                ForEach(athletes, id: \.objectID) { athlete in
                    SkillAthleteRowView(athlete: athlete)
                        .padding(.leading, 28)
                }
            }
        }
    }
}
