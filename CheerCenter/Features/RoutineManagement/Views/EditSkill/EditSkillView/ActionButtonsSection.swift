//
//  ActionButtonsSection.swift
//  CheerCenter
//
//  Created by Ian Richardson on 1/9/26.
//

import CoreData
import SwiftUI

/// Quick actions section with buttons for skill management
struct ActionButtonsSection: View {
    let skill: Skill
    let skillViewModel: SkillViewModel
    @Binding var showingSkillSelection: Bool
    @Binding var showingAssignment: Bool
    @Binding var showingMoveMenu: Bool
    @Binding var showingDuplicateConfirmation: Bool
    @Binding var showingDeleteConfirmation: Bool
    let onDismiss: (() -> Void)?
    let environmentDismiss: DismissAction

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Text("Quick Actions")
                    .font(.headline)
                    .foregroundColor(.secondary)
                Spacer()
            }

            VStack(spacing: 12) {
                // Change Skill button
                ActionButtonView(
                    title: "Change Skill",
                    action: { showingSkillSelection = true },
                    style: .secondary,
                    iconName: "arrow.triangle.2.circlepath"
                )

                // Assignment button
                let isStunt = skillViewModel.isStuntSkill(skill.name ?? "") || skillViewModel.isTossSkill(skill.name ?? "")
                let hasAssignments = isStunt ? !(skill.stuntGroups?.allObjects.isEmpty ?? true) : !(skill.athletes?.allObjects.isEmpty ?? true)
                ActionButtonView(
                    title: isStunt
                        ? (hasAssignments ? "Modify Groups" : "Assign Groups")
                        : (hasAssignments ? "Modify Athletes" : "Assign Athletes"),
                    action: { showingAssignment = true },
                    style: .primary,
                    iconName: isStunt ? "person.3.fill" : "person.fill"
                )

                // Done button
                ActionButtonView(
                    title: "Done",
                    action: {
                        if let onDismiss = onDismiss {
                            onDismiss()
                        } else {
                            environmentDismiss()
                        }
                    },
                    style: .primary,
                    iconName: "checkmark"
                )

                // Additional action buttons
                HStack(spacing: 12) {
                    ActionButtonView(
                        title: "Move",
                        action: { showingMoveMenu = true },
                        style: .secondary,
                        iconName: "arrow.right.square"
                    )

                    ActionButtonView(
                        title: "Duplicate",
                        action: { showingDuplicateConfirmation = true },
                        style: .secondary,
                        iconName: "doc.on.doc"
                    )
                }

                // Delete button (full width)
                ActionButtonView(
                    title: "Delete Skill",
                    action: { showingDeleteConfirmation = true },
                    style: .destructive,
                    iconName: "trash"
                )
                .accessibilityLabel("Delete this skill")
            }
        }
        .padding()
    }
}
