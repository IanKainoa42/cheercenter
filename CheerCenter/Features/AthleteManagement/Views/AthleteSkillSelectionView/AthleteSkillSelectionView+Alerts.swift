//
//  AthleteSkillSelectionView+Alerts.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import SwiftUI

struct AthleteSkillSelectionAlerts: ViewModifier {
    @Binding var showingSaveConfirmation: Bool
    @Binding var showingStuntGroupAssignment: Bool
    let selectedSkill: OfficialSkill?
    let athlete: Athlete
    let createdSkill: Skill?
    let availableAthletes: [Athlete]
    let initialStuntAssignment: StuntGroupAssignment?
    let onConfirmAssignment: () -> Void
    let onStuntGroupAssignment: (StuntGroupAssignment) -> Void
    let onCancelStuntGroupAssignment: () -> Void
    let onDismiss: () -> Void

    func body(content: Content) -> some View {
        content
            // Confirmation Alert
            .alert("Confirm Skill Assignment", isPresented: $showingSaveConfirmation) {
                Button("Cancel", role: .cancel) {}
                Button(
                    isStuntOrTossSkill ? "Assign Stunt Group" : "Assign Skill", role: .destructive
                ) {
                    onConfirmAssignment()
                }
            } message: {
                if let skill = selectedSkill {
                    Text(
                        "Are you sure you want to assign '\(skill.name)' to \(athlete.name ?? "this athlete")?"
                    )
                } else {
                    Text("Please select a skill first.")
                }
            }

            // Stunt Group Assignment Sheet
            .sheet(isPresented: $showingStuntGroupAssignment) {
                if let skill = createdSkill {
                    UnifiedStuntPositionView(
                        skill: skill,
                        attemptNumber: nil,
                        athletes: availableAthletes,
                        initialAssignment: initialStuntAssignment,
                        onSave: { assignment in
                            onStuntGroupAssignment(assignment)
                        },
                        onCancel: {
                            onCancelStuntGroupAssignment()
                        }
                    )
                    .onDisappear {
                        // Note: Notification will be posted by the parent ViewModel
                        onDismiss()
                    }
                }
            }
    }

    private var isStuntOrTossSkill: Bool {
        guard let skill = selectedSkill else { return false }
        return OfficialSkillsData.shared.isStuntSkillName(skill.name)
            || OfficialSkillsData.shared.isTossSkillName(skill.name)
    }
}

#Preview {
    let context = PersistenceController.preview.container.viewContext
    let athlete = Athlete(context: context)
    athlete.name = "John Doe"

    return Text("Preview")
        .modifier(
            AthleteSkillSelectionAlerts(
                showingSaveConfirmation: .constant(false),
                showingStuntGroupAssignment: .constant(false),
                selectedSkill: nil,
                athlete: athlete,  // Pass athlete
                createdSkill: nil,
                availableAthletes: [],
                initialStuntAssignment: nil,
                onConfirmAssignment: {},
                onStuntGroupAssignment: { _ in },
                onCancelStuntGroupAssignment: {},
                onDismiss: {}
            ))
}
