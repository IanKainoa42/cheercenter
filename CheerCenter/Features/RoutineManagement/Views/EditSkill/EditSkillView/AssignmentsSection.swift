//
//  AssignmentsSection.swift
//  CheerCenter
//
//  Created by Ian Richardson on 1/9/26.
//

import CoreData
import SwiftUI

/// Section displaying athlete or stunt group assignments for a skill
struct AssignmentsSection: View {
    let skill: Skill
    let skillViewModel: SkillViewModel
    let sortedAthletes: [Athlete]
    let sortedStuntGroups: [StuntGroup]

    private var isStuntSkill: Bool {
        skillViewModel.isStuntOrTossSkill(skill)
    }

    private var hasAssignments: Bool {
        isStuntSkill
            ? !(skill.stuntGroups?.allObjects.isEmpty ?? true)
            : !(skill.athletes?.allObjects.isEmpty ?? true)
    }

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Text(isStuntSkill ? "Assigned Stunt Groups" : "Assigned Athletes")
                    .font(.headline)
                    .foregroundColor(.secondary)
                Spacer()

                if hasAssignments {
                    let count =
                        isStuntSkill
                        ? (skill.stuntGroups?.count ?? 0)
                        : (skill.athletes?.count ?? 0)
                    Text("\(count)")
                        .font(.caption)
                        .foregroundColor(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.accentColor)
                        .cornerRadius(AppConfiguration.UI.mediumCornerRadius)
                }
            }

            if hasAssignments {
                if isStuntSkill {
                    StuntGroupsList(stuntGroups: sortedStuntGroups)
                } else {
                    AthletesList(athletes: sortedAthletes)
                }
            } else {
                CompactEmptyStateView(
                    message: isStuntSkill ? "No stunt groups assigned" : "No athletes assigned",
                    systemImage: isStuntSkill ? "person.3" : "person",
                    style: .plain
                )
                .padding(.vertical, 8)
            }
        }
        .padding()
        .background(Color.green.opacity(0.05))
        .cornerRadius(AppConfiguration.UI.mediumCornerRadius)
    }
}
