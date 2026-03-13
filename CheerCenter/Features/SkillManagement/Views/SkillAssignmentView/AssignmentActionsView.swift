//
//  AssignmentActionsView.swift
//  CheerCenter
//
//  Created by Ian Richardson on 1/9/26.
//

import SwiftUI

/// Action buttons for managing assignments
struct AssignmentActionsView: View {
    let isStuntSkill: Bool
    let hasAssignments: Bool
    let hasIndividualAssignments: Bool
    let isAssigning: Bool
    let canQuickAssignGroups: Bool
    let onQuickAssignGroups: () -> Void
    let onCreateStuntGroup: () -> Void
    let onAssignExistingGroup: () -> Void
    let onConvertAthleteAssignment: () -> Void
    let onModifyAthletes: () -> Void
    let onClearAll: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            if isStuntSkill {
                ActionButtonView(
                    title: hasAssignments ? "Adjust Group Count" : "Set Group Count",
                    action: onQuickAssignGroups,
                    style: .primary,
                    isLoading: isAssigning,
                    isDisabled: isAssigning || !canQuickAssignGroups,
                    iconName: "number.circle.fill"
                )

                ActionButtonView(
                    title: hasAssignments ? "Add Specific Group" : "Create Specific Group",
                    action: onCreateStuntGroup,
                    style: .secondary,
                    isLoading: isAssigning,
                    isDisabled: isAssigning,
                    iconName: hasAssignments ? "plus.circle.fill" : "person.3.fill"
                )

                ActionButtonView(
                    title: hasAssignments ? "Modify Groups" : "Assign Groups",
                    action: onAssignExistingGroup,
                    style: .secondary,
                    isLoading: isAssigning,
                    isDisabled: isAssigning,
                    iconName: "person.3"
                )

                if hasIndividualAssignments && !hasAssignments {
                    ActionButtonView(
                        title: "Convert Athlete Assignment",
                        action: onConvertAthleteAssignment,
                        style: .secondary,
                        isLoading: isAssigning,
                        isDisabled: isAssigning,
                        iconName: "person.fill.badge.plus"
                    )
                }
            } else {
                ActionButtonView(
                    title: hasAssignments ? "Modify Athletes" : "Assign Athletes",
                    action: onModifyAthletes,
                    style: .primary,
                    isLoading: isAssigning,
                    isDisabled: isAssigning,
                    iconName: "person.fill"
                )
            }

            if hasAssignments {
                ActionButtonView(
                    title: "Clear All Assignments",
                    action: onClearAll,
                    style: .destructive,
                    isLoading: isAssigning,
                    isDisabled: isAssigning,
                    iconName: "trash"
                )
            }
        }
    }
}
