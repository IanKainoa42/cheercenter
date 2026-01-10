//
//  AssignmentStatusIndicator.swift
//  CheerCenter
//
//  Created by Ian Richardson on 1/9/26.
//

import CoreData
import SwiftUI

/// Status indicator showing whether a skill has assignments
struct AssignmentStatusIndicator: View {
    let skill: Skill

    private var isAssigned: Bool {
        !(skill.athletes?.allObjects.isEmpty ?? true)
            || !(skill.stuntGroups?.allObjects.isEmpty ?? true)
    }

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: isAssigned ? "checkmark.circle.fill" : "exclamationmark.circle")
                .foregroundColor(isAssigned ? .green : .orange)

            Text(isAssigned ? "Assigned" : "Unassigned")
                .font(.caption)
                .foregroundColor(isAssigned ? .green : .orange)
        }
    }
}
