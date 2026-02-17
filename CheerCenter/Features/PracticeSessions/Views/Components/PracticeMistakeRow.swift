//
//  PracticeMistakeRow.swift
//  CheerCenter
//
//  Created by Ian Richardson on 1/9/26.
//

import CoreData
import SwiftUI

/// Individual row displaying a mistake with expandable detail editor
struct PracticeMistakeRow: View {
    let mistake: PartialMistakeReport
    let allSkills: [Skill]
    let allStuntGroups: [StuntGroup]
    let attendanceStatuses: [Athlete: AttendanceStatus]
    let onUpdate: (PartialMistakeReport) -> Void
    let onRemove: () -> Void

    @State private var isExpanded = false

    private var isComplete: Bool {
        mistake.isComplete
    }

    private var accessibilityLabelString: String {
        var components: [String] = []

        // Mistake Type
        if let type = mistake.mistakeType {
            components.append(type.rawValue)
        } else {
            components.append("Mistake")
        }

        // Deduction
        let deduction: Double
        if let complete = mistake.toMistakeReport() {
            deduction = complete.deduction
        } else if let type = mistake.mistakeType {
            deduction = type.recommendedDeduction
        } else {
            deduction = 0
        }

        if deduction > 0 {
            components.append("\(String(format: "%.2f", deduction)) points")
        }

        // Status/Details
        if !isComplete {
            components.append("Details missing")
        } else {
            if let skill = mistake.skill {
                components.append("on \(skill.name ?? "Skill")")
            } else if let group = mistake.stuntGroup {
                components.append("on \(group.name ?? "Group")")
            } else if let athlete = mistake.athlete {
                components.append("by \(AthleteNameFormatter.fullName(for: athlete))")
            }
        }

        return components.joined(separator: ", ")
    }

    var body: some View {
        VStack(spacing: 0) {
            // Minimal Display
            ZStack(alignment: .bottomTrailing) {
                // Main Expand Action
                Button(action: {
                    withAnimation {
                        isExpanded.toggle()
                    }
                }) {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            HStack(spacing: 6) {
                                if let mistakeType = mistake.mistakeType {
                                    Text(mistakeType.rawValue)
                                        .font(.subheadline)
                                        .fontWeight(.semibold)
                                        .foregroundColor(.red)
                                } else {
                                    Text("Mistake")
                                        .font(.subheadline)
                                        .foregroundColor(.secondary)
                                }

                                if !isComplete {
                                    Text("•")
                                        .foregroundColor(.orange)
                                    Text("Add Details")
                                        .font(.caption2)
                                        .foregroundColor(.orange)
                                        .fontWeight(.medium)
                                }
                            }

                            if isComplete {
                                // Show details without repeating mistake type (already shown as title)
                                if let skill = mistake.skill {
                                    Text(skill.name ?? "Unknown Skill")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                } else if let group = mistake.stuntGroup {
                                    Text(group.name ?? "Stunt Group")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                } else if let athlete = mistake.athlete {
                                    Text(AthleteNameFormatter.fullName(for: athlete))
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                } else {
                                    Text("Generic")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                            } else {
                                Text("Tap to add details")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                    .italic()
                            }
                        }

                        Spacer()

                        VStack(alignment: .trailing, spacing: 4) {
                            if let completeMistake = mistake.toMistakeReport() {
                                Text("\(completeMistake.deduction, specifier: "%.2f") pts")
                                    .font(.subheadline)
                                    .fontWeight(.semibold)
                                    .foregroundColor(.red)
                            } else if let type = mistake.mistakeType {
                                Text(
                                    "\(type.recommendedDeduction, specifier: "%.2f") pts"
                                )
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                            }

                            // Ghost view to reserve space for the overlaid delete button
                            Image(systemName: "xmark.circle.fill")
                                .font(.title3)
                                .opacity(0)
                        }
                    }
                    .padding(12)
                    .background(
                        RoundedRectangle(cornerRadius: AppConfiguration.UI.smallCornerRadius)
                            .fill(isComplete ? Color(.systemGray6) : Color.orange.opacity(0.1))
                    )
                }
                .buttonStyle(.plain)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(accessibilityLabelString)
                .accessibilityHint(
                    isExpanded ? "Double tap to collapse details" : "Double tap to view details"
                )

                // Overlaid Delete Action
                Button(action: onRemove) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.red)
                        .font(.title3)
                }
                .accessibilityLabel("Remove mistake")
                .padding(12) // Match container padding
            }

            // Expanded Detail Form
            if isExpanded {
                InlineMistakeDetailForm(
                    mistake: mistake,
                    attendanceStatuses: attendanceStatuses,
                    allSkills: allSkills,
                    allStuntGroups: allStuntGroups,
                    onSave: { type, athlete, group, skill in
                        var updated = mistake
                        updated.mistakeType = type
                        updated.athlete = athlete
                        updated.stuntGroup = group
                        updated.skill = skill
                        onUpdate(updated)
                    },
                    onDelete: onRemove,
                    onCollapse: {
                        withAnimation {
                            isExpanded = false
                        }
                    }
                )
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
    }
}
