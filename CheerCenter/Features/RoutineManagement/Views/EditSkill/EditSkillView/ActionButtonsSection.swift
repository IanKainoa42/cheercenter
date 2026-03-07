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
                Button(action: {
                    showingSkillSelection = true
                }) {
                    HStack {
                        Image(systemName: "arrow.triangle.2.circlepath")
                        Text("Change Skill")
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.purple)
                    .foregroundColor(.white)
                    .cornerRadius(AppConfiguration.UI.mediumCornerRadius)
                }

                // Assignment button
                Button(action: {
                    showingAssignment = true
                }) {
                    HStack {
                        let isStunt = skillViewModel.isStuntSkill(skill.name ?? "") || skillViewModel.isTossSkill(skill.name ?? "")
                        let hasAssignments = isStunt ? !(skill.stuntGroups?.allObjects.isEmpty ?? true) : !(skill.athletes?.allObjects.isEmpty ?? true)

                        Image(systemName: isStunt ? "person.3.fill" : "person.fill")
                        Text(
                            isStunt
                                ? (hasAssignments ? "Modify Groups" : "Assign Groups")
                                : (hasAssignments ? "Modify Athletes" : "Assign Athletes")
                        )
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.accentColor)
                    .foregroundColor(.white)
                    .cornerRadius(AppConfiguration.UI.mediumCornerRadius)
                }

                // Done button
                Button(action: {
                    if let onDismiss = onDismiss {
                        onDismiss()
                    } else {
                        environmentDismiss()
                    }
                }) {
                    HStack {
                        Image(systemName: "checkmark")
                        Text("Done")
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.green)
                    .foregroundColor(.white)
                    .cornerRadius(AppConfiguration.UI.mediumCornerRadius)
                }

                // Additional action buttons
                HStack(spacing: 12) {
                    Button(action: {
                        showingMoveMenu = true
                    }) {
                        HStack {
                            Image(systemName: "arrow.right.square")
                            Text("Move")
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.orange)
                        .foregroundColor(.white)
                        .cornerRadius(AppConfiguration.UI.smallCornerRadius)
                    }

                    Button(action: {
                        showingDuplicateConfirmation = true
                    }) {
                        HStack {
                            Image(systemName: "doc.on.doc")
                            Text("Duplicate")
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(AppConfiguration.Colors.primary)
                        .foregroundColor(.white)
                        .cornerRadius(AppConfiguration.UI.smallCornerRadius)
                    }
                }

                // Delete button (full width)
                Button(action: {
                    showingDeleteConfirmation = true
                }) {
                    HStack {
                        Image(systemName: "trash")
                        Text("Delete Skill")
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.red)
                    .foregroundColor(.white)
                    .cornerRadius(AppConfiguration.UI.mediumCornerRadius)
                }
                .accessibilityLabel("Delete this skill")
            }
        }
        .padding()
    }
}
