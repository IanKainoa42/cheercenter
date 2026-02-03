//
//  ExpandableSkillRowView.swift
//  CheerCenter
//
//  Created by Ian Richardson on 1/9/26.
//

import CoreData
import SwiftUI

/// Expandable row showing a skill with its assigned athletes or stunt groups
struct ExpandableSkillRowView: View {
    let skill: Skill
    let isSelected: Bool
    let isExpanded: Bool
    @Binding var expandedStuntGroups: Set<StuntGroup>
    @Binding var attemptedStuntGroups: Set<StuntGroup>
    let attendanceStatuses: [Athlete: AttendanceStatus]
    let onToggleSelection: () -> Void
    let onToggleExpansion: () -> Void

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

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Skill Row
            HStack(spacing: 8) {
                // Expansion chevron (only if has children)
                if hasChildren {
                    Button(action: onToggleExpansion) {
                        Image(systemName: isExpanded ? "chevron.down" : "chevron.right")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(PlainButtonStyle())
                } else {
                    Spacer()
                        .frame(width: 44)
                }

                // Skill name
                SkillRow(skill: skill)
                    .font(.subheadline)

                // Selection indicator
                Button(action: onToggleSelection) {
                    if isSelected {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.blue)
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    } else {
                        Image(systemName: "circle")
                            .foregroundColor(.gray)
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                }
                .buttonStyle(PlainButtonStyle())
            }
            .padding(.vertical, 8)
            .padding(.horizontal, 4)
            .contentShape(Rectangle())

            // Expanded content
            if isExpanded {
                if skillType == .stunting {
                    // Show stunt groups
                    ForEach(stuntGroups, id: \.objectID) { group in
                        ExpandableStuntGroupRowView(
                            stuntGroup: group,
                            isExpanded: expandedStuntGroups.contains(group),
                            isSelected: isSelected && attemptedStuntGroups.contains(group),
                            onToggleExpansion: {
                                if expandedStuntGroups.contains(group) {
                                    expandedStuntGroups.remove(group)
                                } else {
                                    expandedStuntGroups.insert(group)
                                }
                            },
                            onToggleSelection: {
                                if attemptedStuntGroups.contains(group) {
                                    attemptedStuntGroups.remove(group)
                                } else {
                                    attemptedStuntGroups.insert(group)
                                    // Ensure skill is selected if a group is selected
                                    if !isSelected {
                                        onToggleSelection()
                                    }
                                }
                            }
                        )
                        .padding(.leading, 28)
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
}
