//
//  MistakeDetailExpander.swift
//  CheerCenter
//
//  Created by Ian Richardson on 1/9/26.
//

import CoreData
import SwiftUI

/// Expandable detail form for adding context to a mistake report
struct MistakeDetailExpander: View {
    let mistake: PartialMistakeReport
    let allSkills: [Skill]
    let attendanceStatuses: [Athlete: AttendanceStatus]
    let onSave: (PartialMistakeReport) -> Void
    let onCancel: () -> Void

    @State private var selectedPath: DetailPath?
    @State private var selectedSkill: Skill?
    @State private var selectedAthlete: Athlete?
    @State private var selectedStuntGroup: StuntGroup?

    enum DetailPath {
        case skill
        case athlete
        case stuntGroup
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Path Selection (if not already chosen)
            if selectedPath == nil {
                Text("Add details by selecting:")
                    .font(.subheadline)
                    .fontWeight(.medium)

                HStack(spacing: 8) {
                    Button(action: { selectedPath = .skill }) {
                        Text("Skill")
                            .font(.subheadline)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(Color.blue)
                            .foregroundColor(.white)
                            .cornerRadius(AppConfiguration.UI.smallCornerRadius)
                    }

                    Button(action: { selectedPath = .athlete }) {
                        Text("Athlete")
                            .font(.subheadline)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(Color.blue)
                            .foregroundColor(.white)
                            .cornerRadius(AppConfiguration.UI.smallCornerRadius)
                    }

                    if mistake.mistakeType?.applicableSkillTypes.contains(.stunting) == true {
                        Button(action: { selectedPath = .stuntGroup }) {
                            Text("Stunt Group")
                                .font(.subheadline)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 8)
                                .background(Color.blue)
                                .foregroundColor(.white)
                                .cornerRadius(AppConfiguration.UI.smallCornerRadius)
                        }
                    }
                }
            }

            // Skill Path
            if selectedPath == .skill {
                SkillPathSelector(
                    allSkills: allSkills,
                    mistakeType: mistake.mistakeType,
                    selectedSkill: $selectedSkill,
                    selectedAthlete: $selectedAthlete,
                    selectedStuntGroup: $selectedStuntGroup,
                    attendanceStatuses: attendanceStatuses
                )
            }

            // Athlete Path
            if selectedPath == .athlete {
                AthletePathSelector(
                    allSkills: allSkills,
                    attendanceStatuses: attendanceStatuses,
                    selectedAthlete: $selectedAthlete,
                    selectedSkill: $selectedSkill
                )
            }

            // Stunt Group Path
            if selectedPath == .stuntGroup {
                StuntGroupPathSelector(
                    allSkills: allSkills,
                    selectedStuntGroup: $selectedStuntGroup,
                    selectedSkill: $selectedSkill,
                    attendanceStatuses: attendanceStatuses
                )
            }

            // Action Buttons
            HStack {
                Button("Cancel", action: onCancel)
                    .buttonStyle(.bordered)

                Spacer()

                Button("Save") {
                    var updated = mistake
                    updated.skill = selectedSkill
                    updated.athlete = selectedAthlete
                    updated.stuntGroup = selectedStuntGroup
                    onSave(updated)
                }
                .buttonStyle(.borderedProminent)
                .disabled(
                    selectedSkill == nil && selectedAthlete == nil && selectedStuntGroup == nil)
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(AppConfiguration.UI.smallCornerRadius)
        .onAppear {
            // Initialize from existing mistake
            selectedSkill = mistake.skill
            selectedAthlete = mistake.athlete
            selectedStuntGroup = mistake.stuntGroup

            // Auto-select path if we have existing data
            if mistake.skill != nil {
                selectedPath = .skill
            } else if mistake.athlete != nil {
                selectedPath = .athlete
            } else if mistake.stuntGroup != nil {
                selectedPath = .stuntGroup
            }
        }
    }
}
