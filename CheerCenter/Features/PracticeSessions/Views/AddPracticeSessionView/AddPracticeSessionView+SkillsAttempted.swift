//
//  AddPracticeSessionView+SkillsAttempted.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/21/24.
//

import CoreData
import SwiftUI

/// Main container view for the skills attempted section
/// Extracted components are in AddPracticeSessionView+SkillsAttempted/ directory
struct AddPracticeSessionViewSkillsAttempted: View {
    let allSkills: [Skill]
    @Binding var selectedSkills: Set<Skill>
    @Binding var attemptedStuntGroups: [Skill: Set<StuntGroup>]
    let attendanceStatuses: [Athlete: AttendanceStatus]

    @State private var isExpanded = false

    private var selectedCount: Int {
        selectedSkills.count
    }

    private var stuntingSkills: [Skill] {
        allSkills.filter { SkillType.type(for: $0) == .stunting }
    }

    private var tumblingSkills: [Skill] {
        allSkills.filter { SkillType.type(for: $0) == .tumbling }
    }

    private var jumpingSkills: [Skill] {
        allSkills.filter { SkillType.type(for: $0) == .jumping }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header
            HStack {
                Text("What skills are attempted?")
                    .font(.headline)
                    .fontWeight(.semibold)

                Spacer()

                Text("\(selectedCount) selected")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }

            // Quick Action Buttons
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    QuickActionButton(
                        title: "Full Out",
                        action: { selectFullOut() }
                    )

                    QuickActionButton(
                        title: "Stunts",
                        action: { selectStunts() }
                    )

                    QuickActionButton(
                        title: "Tumbling",
                        action: { selectTumbling() }
                    )

                    QuickActionButton(
                        title: "Jumps",
                        action: { addJumps() }
                    )
                }
                .padding(.vertical, 4)
            }

            // Expandable Detail View
            if isExpanded {
                VStack(alignment: .leading, spacing: 12) {
                    // Skill Tree View with integrated athlete/stunt group details
                    SkillTreeView(
                        allSkills: allSkills,
                        selectedSkills: $selectedSkills,
                        attemptedStuntGroups: $attemptedStuntGroups,
                        attendanceStatuses: attendanceStatuses
                    )
                }
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(8)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }

            // Expand/Collapse Button
            Button(action: { withAnimation { isExpanded.toggle() } }) {
                HStack {
                    Text(isExpanded ? "Hide Details" : "Show Details")
                        .font(.subheadline)
                        .foregroundColor(.blue)
                    Spacer()
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .foregroundColor(.blue)
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
    }

    // MARK: - Quick Actions

    private func selectFullOut() {
        selectedSkills = Set(allSkills)
    }

    private func selectStunts() {
        selectedSkills = Set(stuntingSkills)
    }

    private func selectTumbling() {
        selectedSkills = Set(tumblingSkills)
    }

    private func addJumps() {
        let jumpSet = Set(jumpingSkills)
        selectedSkills.formUnion(jumpSet)
    }
}
