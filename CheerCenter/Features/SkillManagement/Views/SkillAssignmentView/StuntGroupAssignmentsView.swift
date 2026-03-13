//
//  StuntGroupAssignmentsView.swift
//  CheerCenter
//
//  Created by Ian Richardson on 1/9/26.
//

import CoreData
import SwiftUI

/// List of assigned stunt groups with edit/remove actions
struct StuntGroupAssignmentsView: View {
    let skill: Skill
    let onEdit: (StuntGroupAssignment, StuntGroup) -> Void
    let onRemove: (StuntGroup) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let stuntGroups = CoreDataSafetyUtils.safeGetObjects(
                skill.stuntGroups, as: StuntGroup.self) {
                ForEach(Array(stuntGroups), id: \.objectID) { stuntGroup in
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(stuntGroup.name ?? "Unnamed Group")
                                .font(.subheadline.weight(.medium))

                            Text(memberSummary(for: stuntGroup))
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }

                        Spacer()

                        Button("Edit") {
                            if let assignment = assignment(from: stuntGroup) {
                                onEdit(assignment, stuntGroup)
                            }
                        }
                        .font(.caption)
                        .foregroundColor(AppConfiguration.Colors.primary)

                        Button("Remove") {
                            onRemove(stuntGroup)
                        }
                        .font(.caption)
                        .foregroundColor(.red)
                    }
                    .padding(.vertical, 4)
                }
            }
        }
    }

    private func assignment(from group: StuntGroup) -> StuntGroupAssignment? {
        StuntGroupAssignment(
            flyer: group.flyer,
            spotter: group.spotter,
            mainBase: group.mainBase,
            sideBase: group.sideBase,
            frontSpot: group.frontSpot,
            groupName: group.name
        )
    }

    private func memberSummary(for group: StuntGroup) -> String {
        let members = group.orderedAthletes.map(AthleteNameFormatter.fullName(for:))
        guard !members.isEmpty else { return "No athletes assigned" }
        return members.joined(separator: ", ")
    }
}
