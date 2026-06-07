//
//  AddPracticeSessionView+SkillsAttempted.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/21/24.
//

import CheerRulesKit
import CoreData
import SwiftUI

/// Main container view for the skills attempted section
/// Extracted components are in AddPracticeSessionView+SkillsAttempted/ directory
struct AddPracticeSessionViewSkillsAttempted: View {
    let allSkills: [Skill]
    @Binding var selectedSkills: Set<Skill>
    @Binding var attemptedStuntGroups: [Skill: Set<StuntGroup>]

    @State private var isExpanded = false

    // State for detailed expansion
    @State private var expandedSections: Set<String> = []
    @State private var expandedSkills: Set<Skill> = []
    @State private var expandedStuntGroups: Set<StuntGroup> = []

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
        VStack(alignment: .leading, spacing: AppConfiguration.UI.mediumPadding) {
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
                HStack(spacing: AppConfiguration.UI.listSpacing) {
                    QuickActionButton(
                        title: "Full Out"
                    ) { selectFullOut() }

                    QuickActionButton(
                        title: "Stunts"
                    ) { selectStunts() }

                    QuickActionButton(
                        title: "Tumbling"
                    ) { selectTumbling() }

                    QuickActionButton(
                        title: "Jumps"
                    ) { addJumps() }
                }
                .padding(.vertical, 4)
            }

            // Expandable Detail View
            if isExpanded {
                RoutineSkillList(
                    skills: allSkills.sorted { ($0.name ?? "") < ($1.name ?? "") },
                    selectionMode: .multi,
                    multiSelection: $selectedSkills,
                    showSearch: false,
                    scrollable: false,
                    expandedSkills: $expandedSkills,
                    expandedStuntGroups: $expandedStuntGroups,
                    attemptedStuntGroups: $attemptedStuntGroups,
                    externalExpandedSections: $expandedSections
                )
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(AppConfiguration.UI.smallCornerRadius)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }

            // Expand/Collapse Button
            Button(action: { withAnimation { isExpanded.toggle() } }) {
                HStack {
                    Text(isExpanded ? "Hide Details" : "Show Details")
                        .font(.subheadline)
                        .foregroundColor(AppConfiguration.Colors.primary)
                    Spacer()
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .foregroundColor(AppConfiguration.Colors.primary)
                        .accessibilityHidden(true)
                }
            }
            .accessibilityValue(isExpanded ? "Expanded" : "Collapsed")
            .accessibilityHint(isExpanded ? "Collapses details" : "Expands details")
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(AppConfiguration.UI.mediumCornerRadius)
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
