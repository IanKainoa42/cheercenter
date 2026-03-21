//
//  AthleteAssignmentsView.swift
//  CheerCenter
//
//  Created by Ian Richardson on 1/9/26.
//

import CoreData
import SwiftUI

/// List of assigned athletes with remove actions
struct AthleteAssignmentsView: View {
    let skill: Skill
    let onRemove: (Athlete) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let athletes = CoreDataSafetyUtils.safeGetObjects(skill.athletes, as: Athlete.self),
               !athletes.isEmpty {
                ForEach(Array(athletes), id: \.objectID) { athlete in
                    HStack {
                        Text(athlete.name ?? "Unknown Athlete")
                            .font(.subheadline)

                        Spacer()

                        Button("Remove") {
                            onRemove(athlete)
                        }
                        .font(.caption)
                        .foregroundColor(.red)
                    }
                    .padding(.vertical, 4)
                }
            } else {
                CompactEmptyStateView(
                    message: "No athletes assigned yet",
                    systemImage: "person.badge.plus"
                )
            }
        }
    }
}
