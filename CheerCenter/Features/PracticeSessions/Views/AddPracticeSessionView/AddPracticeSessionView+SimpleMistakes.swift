//
//  AddPracticeSessionView+SimpleMistakes.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/21/24.
//

import CheerRulesKit
import CoreData
import SwiftUI

/// Main container view for the simple mistakes section
/// Extracted components are in AddPracticeSessionView+SimpleMistakes/ directory
struct AddPracticeSessionViewSimpleMistakes: View {
    let allSkills: [Skill]
    let allStuntGroups: [StuntGroup]
    let attendanceStatuses: [Athlete: AttendanceStatus]
    @Binding var reportedMistakes: [PartialMistakeReport]
    let onAdd: (PartialMistakeReport) -> Void
    let onUpdate: (PartialMistakeReport) -> Void
    let onRemove: (PartialMistakeReport) -> Void

    private var commonMistakeTypes: [PerformanceStatus] {
        [
            .buildingFall,
            .athleteFall,
            .majorBuildingFall,
            .majorAthleteFall,
            .buildingBobble,
            .missedSkill,
        ]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: AppConfiguration.UI.mediumPadding) {
            // Header
            HStack {
                Text("What mistakes were there?")
                    .font(.headline)
                    .fontWeight(.semibold)

                Spacer()

                if !reportedMistakes.isEmpty {
                    let totalDeduction =
                        reportedMistakes
                        .compactMap { $0.mistakeType?.recommendedDeduction }
                        .reduce(0.0, +)
                    Text("\(totalDeduction, specifier: "%.2f") pts")
                        .font(.subheadline)
                        .foregroundColor(.red)
                        .fontWeight(.semibold)
                }
            }

            // Simple Mistake Type Selector
            PerformanceStatusSelector(
                selection: .constant(nil),
                availableTypes: commonMistakeTypes,
                style: .card,
                showPoints: true
            ) { mistakeType in
                let partial = PartialMistakeReport(mistakeType: mistakeType)
                onAdd(partial)
            }

            // List of Reported Mistakes
            if reportedMistakes.isEmpty {
                Text("No mistakes reported")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .italic()
                    .padding(.vertical, AppConfiguration.UI.smallPadding)
            } else {
                VStack(alignment: .leading, spacing: AppConfiguration.UI.listSpacing) {
                    ForEach(reportedMistakes) { mistake in
                        PracticeMistakeRow(
                            mistake: mistake,
                            allSkills: allSkills,
                            allStuntGroups: allStuntGroups,
                            attendanceStatuses: attendanceStatuses,
                            onUpdate: { updated in
                                onUpdate(updated)
                            },
                            onRemove: {
                                onRemove(mistake)
                            }
                        )
                    }
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(AppConfiguration.UI.mediumCornerRadius)
    }
}
