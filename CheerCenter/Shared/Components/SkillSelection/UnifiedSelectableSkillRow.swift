import CoreData
import SwiftUI

/// A unified row for selecting a skill, supporting both simple selection (Run-Thru)
/// and detailed selection with expansion for athletes/stunt groups (Add Practice Session).
struct UnifiedSelectableSkillRow: View {
    let skill: Skill
    let isSelected: Bool
    let onToggleSelection: () -> Void

    // MARK: - Configuration Options

    // Simple Mode
    var isExcluded: Bool = false

    // Detailed Mode
    var showDetails: Bool = false
    var isExpanded: Bool = false
    var expandedStuntGroups: Binding<Set<StuntGroup>>?
    var attemptedStuntGroups: Binding<Set<StuntGroup>>?
    var attendanceStatuses: [Athlete: AttendanceStatus]?
    var onToggleExpansion: (() -> Void)?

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
            // Main Row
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
                        .buttonStyle(PlainButtonStyle())
                    } else {
                        Spacer().frame(width: 44)
                    }
                }

                // Skill Name
                SkillRow(skill: skill)
                    .font(.subheadline)
                    .foregroundColor(isExcluded ? .secondary : .primary)
                    // Note: strikethrough might not propagate perfectly to SkillRow's internal Text depending on implementation,
                    // but it's the standard SwiftUI way.
                    .strikethrough(isExcluded)

                // Trailing Info / Selection
                if isExcluded {
                    Text("Athlete out")
                        .font(.caption2)
                        .foregroundColor(.orange)
                } else {
                    Button(action: onToggleSelection) {
                        Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                            .foregroundColor(isSelected ? .blue : .secondary)
                            .frame(width: 44, height: 44) // Generous hit target
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            }
            .padding(.vertical, showDetails ? 4 : 6)
            .padding(.horizontal, 4)
            .background(isExcluded ? Color.orange.opacity(0.1) : Color.clear)
            .cornerRadius(6)
            .contentShape(Rectangle())
            // Allow tapping the whole row to toggle selection in simple mode?
            // Or detailed mode expansion?
            // Existing ExpandableSkillRowView didn't have a tap on the whole row, just buttons.
            // RunThruSetupView had a Button wrapping the whole row.
            // Let's support tap on row for selection if not excluded.
            .onTapGesture {
                if !isExcluded {
                    onToggleSelection()
                }
            }

            // Expanded Details (Detailed Mode only)
            if showDetails && isExpanded {
                if skillType == .stunting {
                    // Stunt Groups
                    ForEach(stuntGroups, id: \.objectID) { group in
                        ExpandableStuntGroupRowView(
                            stuntGroup: group,
                            isExpanded: expandedStuntGroups?.wrappedValue.contains(group) ?? false,
                            isSelected: isSelected && (attemptedStuntGroups?.wrappedValue.contains(group) ?? false),
                            onToggleExpansion: {
                                if let current = expandedStuntGroups?.wrappedValue {
                                    if current.contains(group) {
                                        expandedStuntGroups?.wrappedValue.remove(group)
                                    } else {
                                        expandedStuntGroups?.wrappedValue.insert(group)
                                    }
                                }
                            },
                            onToggleSelection: {
                                if let current = attemptedStuntGroups?.wrappedValue {
                                    if current.contains(group) {
                                        attemptedStuntGroups?.wrappedValue.remove(group)
                                    } else {
                                        attemptedStuntGroups?.wrappedValue.insert(group)
                                        // Ensure skill is selected if a group is selected
                                        if !isSelected {
                                            onToggleSelection()
                                        }
                                    }
                                }
                            }
                        )
                        .padding(.leading, 28)
                    }
                } else {
                    // Athletes
                    ForEach(athletes, id: \.objectID) { athlete in
                        SkillAthleteRowView(athlete: athlete)
                            .padding(.leading, 28)
                    }
                }
            }
        }
    }
}
