//
//  RunThruDetailEntryView.swift
//  CheerCenter
//
//  Created by Ian Richardson on 2/2/26.
//

import SwiftUI

/// Phase 3: Detail entry screen for post-routine issue documentation
/// Shows all deductions for a skill on one screen for efficiency
struct RunThruDetailEntryView: View {
    @ObservedObject var viewModel: NewRunThruViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var showingSkipConfirmation = false
    @State private var showingDiscardAlert = false

    var body: some View {
        VStack(spacing: 0) {
            // Progress header
            progressHeader

            // Current skill's deductions
            if let issue = viewModel.currentSkillIssue {
                skillDeductionsForm(for: issue)
            } else {
                emptyState
            }

            // Navigation controls
            navigationControls
        }
        .navigationTitle("Add Details")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button(action: {
                    if viewModel.currentSkillIndex > 0 {
                        viewModel.previousSkill()
                    } else {
                        viewModel.goBack()
                    }
                }) {
                    HStack(spacing: 4) {
                        Image(systemName: "chevron.left")
                        Text(viewModel.currentSkillIndex > 0 ? "Previous" : "Recording")
                    }
                }
            }
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("Cancel") {
                    showingDiscardAlert = true
                }
            }
        }
        .alert("Discard Recording?", isPresented: $showingDiscardAlert) {
            Button("Discard", role: .destructive) {
                dismiss()
            }
            Button("Keep Editing", role: .cancel) {}
        } message: {
            Text("Current progress will be lost.")
        }
        .alert("Skip this skill?", isPresented: $showingSkipConfirmation) {
            Button("Skip", role: .destructive) {
                viewModel.skipCurrentSkill()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("All issues for this skill will be logged as 'Multiple Issues' without specific details.")
        }
        .alert("Mark as Clean?", isPresented: $showingDeleteConfirmation) {
            Button("Remove Issue", role: .destructive) {
                viewModel.removeCurrentSkillIssue()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This will remove all flags for this skill and count it as a hit.")
        }
    }

    // MARK: - Progress Header

    private var progressHeader: some View {
        VStack(spacing: 8) {
            // Progress bar
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: AppConfiguration.UI.smallCornerRadius)
                        .fill(Color(.systemGray5))
                        .frame(height: 8)

                    let progress = Double(viewModel.detailEntryProgress.current) / Double(max(1, viewModel.detailEntryProgress.total))
                    RoundedRectangle(cornerRadius: AppConfiguration.UI.smallCornerRadius)
                        .fill(Color.blue)
                        .frame(width: geometry.size.width * progress, height: 8)
                }
            }
            .frame(height: 8)

            // Progress text
            HStack {
                Text("Skill \(viewModel.detailEntryProgress.current) of \(viewModel.detailEntryProgress.total)")
                    .font(.caption)
                    .foregroundColor(.secondary)

                Spacer()

                Text("\(viewModel.completedDeductionCount)/\(viewModel.totalDeductionCount) deductions filled")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding()
        .background(Color(.systemBackground))
    }

    // MARK: - Skill Deductions Form

    private func skillDeductionsForm(for issue: SkillIssueDetail) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                // Skill info card
                skillInfoCard(for: issue)

                // Copy previous button
                if viewModel.canCopyPreviousDeductions {
                    Button(action: {
                        withAnimation {
                            viewModel.copyPreviousDeductions()
                        }
                    }) {
                        Label("Copy from Previous Skill", systemImage: "doc.on.doc")
                            .font(.subheadline)
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .tint(.blue)
                }

                // Deductions list
                deductionsList(for: issue)

                // Add deduction button
                if issue.deductions.count < 10 { // Reasonable max
                    addDeductionButton
                }
            }
            .padding()
        }
    }

    private func skillInfoCard(for issue: SkillIssueDetail) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(issue.skill.name ?? "Unknown Skill")
                        .font(.title3)
                        .fontWeight(.semibold)

                    Text(issue.skill.sectionName ?? "Unknown Section")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }

                Spacer()

                Button(action: { showingDeleteConfirmation = true }) {
                    Image(systemName: "trash")
                        .font(.title3)
                        .foregroundColor(.red)
                        .padding(AppConfiguration.UI.smallPadding)
                        .background(Color.red.opacity(0.1))
                        .clipShape(Circle())
                }
                .padding(.trailing, AppConfiguration.UI.smallPadding)

                VStack(spacing: 2) {
                    Text("\(issue.flagCount)")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.orange)
                    Text(issue.flagCount == 1 ? "issue" : "issues")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
                .padding(AppConfiguration.UI.mediumPadding)
                .background(Color.orange.opacity(0.1))
                .cornerRadius(AppConfiguration.UI.mediumCornerRadius)
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(AppConfiguration.UI.mediumCornerRadius)
    }

    private func deductionsList(for issue: SkillIssueDetail) -> some View {
        let stuntGroups = viewModel.stuntGroupsForCurrentSkill()
        let athletes = viewModel.athletesForCurrentSkill()
        let isStuntSkill = !stuntGroups.isEmpty

        return VStack(alignment: .leading, spacing: 12) {
            Text("Deductions")
                .font(.headline)

            // Use deduction IDs for stable identity
            ForEach(Array(issue.deductions.enumerated()), id: \.element.id) { index, deduction in
                DeductionEntryCard(
                    index: index,
                    deduction: deduction,
                    athletes: isStuntSkill ? [] : athletes,
                    stuntGroups: isStuntSkill ? stuntGroups : [],
                    isStuntSkill: isStuntSkill,
                    skill: issue.skill,
                    canRemove: issue.deductions.count > 1,
                    canCopyPrevious: index > 0 && issue.deductions[index - 1].isComplete,
                    onCopyPrevious: {
                        viewModel.copyPreviousDeduction(at: index)
                    },
                    onUpdate: { athlete, group, isGroup, type, notes in
                        viewModel.updateDeduction(
                            at: index,
                            athlete: athlete,
                            stuntGroup: group,
                            isGroupMistake: isGroup,
                            mistakeType: type,
                            notes: notes
                        )
                    },
                    onRemove: {
                        viewModel.removeDeduction(at: index)
                    }
                )
                .id(deduction.id) // Explicit stable identity
            }
        }
        .animation(.none, value: issue.deductions.count) // Disable animations for count changes
    }

    private var addDeductionButton: some View {
        Button(action: {
            viewModel.addDeductionToCurrentSkill()
        }) {
            HStack {
                Image(systemName: "plus.circle.fill")
                Text("Add Another Deduction")
            }
            .font(.subheadline)
            .foregroundColor(.blue)
            .frame(maxWidth: .infinity)
            .padding()
            .background(Color.blue.opacity(0.1))
            .cornerRadius(AppConfiguration.UI.mediumCornerRadius)
        }
    }

    // MARK: - Navigation Controls

    private var navigationControls: some View {
        HStack(spacing: 12) {
            // Previous button
            Button(action: {
                viewModel.previousSkill()
            }) {
                HStack {
                    Image(systemName: "chevron.left")
                    Text("Previous")
                }
                .font(.subheadline)
                .foregroundColor(.blue)
            }
            .disabled(viewModel.currentSkillIndex == 0)
            .opacity(viewModel.currentSkillIndex == 0 ? 0.5 : 1)

            Spacer()

            // Skip button
            Button(action: {
                showingSkipConfirmation = true
            }) {
                Text("Skip")
                    .font(.subheadline)
                    .foregroundColor(.orange)
            }

            Spacer()

            // Next/Done button
            if viewModel.currentSkillIndex < viewModel.skillIssues.count - 1 {
                Button(action: {
                    viewModel.nextSkill()
                }) {
                    HStack {
                        Text("Next Skill")
                        Image(systemName: "chevron.right")
                    }
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(.white)
                    .padding(.horizontal, AppConfiguration.UI.largePadding)
                    .padding(.vertical, AppConfiguration.UI.smallPadding)
                    .background(viewModel.currentSkillIssue?.isComplete == true ? Color.blue : Color.gray)
                    .cornerRadius(AppConfiguration.UI.largeCornerRadius)
                }
            } else {
                Button(action: {
                    viewModel.proceedToSummary()
                }) {
                    HStack {
                        Text("Review")
                        Image(systemName: "checkmark")
                    }
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(.white)
                    .padding(.horizontal, AppConfiguration.UI.largePadding)
                    .padding(.vertical, AppConfiguration.UI.smallPadding)
                    .background(Color.green)
                    .cornerRadius(AppConfiguration.UI.largeCornerRadius)
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
    }

    // MARK: - Empty State

    private var emptyState: some View {
        EmptyStateView(
            systemImage: "checkmark.circle.fill",
            title: "No Issues to Detail",
            message: "All skills were hit cleanly!",
            iconColor: .green
        ) {
            Button(action: {
                viewModel.proceedToSummary()
            }) {
                Text("View Summary")
                    .font(.headline)
                    .foregroundColor(.white)
                    .padding(.horizontal, AppConfiguration.UI.largePadding)
                    .padding(.vertical, AppConfiguration.UI.mediumPadding)
                    .background(Color.green)
                    .cornerRadius(AppConfiguration.UI.largeCornerRadius)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - Deduction Entry Card

private struct DeductionEntryCard: View {
    let index: Int
    let deduction: DeductionEntry
    let athletes: [Athlete]
    let stuntGroups: [StuntGroup]
    let isStuntSkill: Bool
    let skill: Skill
    let canRemove: Bool
    let canCopyPrevious: Bool
    let onCopyPrevious: () -> Void
    let onUpdate: (Athlete?, StuntGroup?, Bool?, PerformanceStatus?, String?) -> Void
    let onRemove: () -> Void

    @State private var isExpanded = true

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header with expand/collapse and remove
            HStack {
                Button(action: { withAnimation { isExpanded.toggle() } }) {
                    HStack {
                        Image(systemName: isExpanded ? "chevron.down" : "chevron.right")
                            .font(.caption)
                        Text("Deduction \(index + 1)")
                            .font(.subheadline)
                            .fontWeight(.medium)

                        if deduction.isComplete {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(.green)
                                .font(.caption)
                        }
                    }
                    .foregroundColor(.primary)
                }

                Spacer()

                if canRemove {
                    Button(action: onRemove) {
                        Image(systemName: "trash")
                            .font(.caption)
                            .foregroundColor(.red)
                    }
                }
            }

            if isExpanded {
                // Copy Previous Option
                if canCopyPrevious && !deduction.isComplete {
                    Button(action: onCopyPrevious) {
                        Label("Copy from Previous Deduction", systemImage: "arrow.up.doc")
                            .font(.subheadline)
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .tint(.blue)
                    .padding(.bottom, 8)
                }

                // Who section
                whoSection

                // What section
                whatSection

                // Summary of selection
                if deduction.isComplete {
                    selectionSummary
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(AppConfiguration.UI.mediumCornerRadius)
        .overlay(
            RoundedRectangle(cornerRadius: AppConfiguration.UI.mediumCornerRadius)
                .stroke(deduction.isComplete ? Color.green.opacity(0.5) : Color.gray.opacity(0.2), lineWidth: 1)
        )
    }

    private var whoSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Who?")
                .font(.caption)
                .foregroundColor(.secondary)

            if isStuntSkill {
                // Stunt skill: Show stunt groups only
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 100), spacing: 8)], spacing: 8) {
                    // "Whole Group" option for when all groups messed up together
                    SelectableChip(
                        title: "All Groups",
                        isSelected: deduction.isGroupMistake,
                        action: { onUpdate(nil, nil, true, nil, nil) }
                    )

                    ForEach(stuntGroups, id: \.objectID) { group in
                        SelectableChip(
                            title: group.name ?? "Group",
                            isSelected: deduction.stuntGroup?.objectID == group.objectID,
                            action: { onUpdate(nil, group, false, nil, nil) }
                        )
                    }
                }
            } else {
                // Non-stunt skill (tumbling, jumping, etc.): Show individual athletes only
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 90), spacing: 8)], spacing: 8) {
                    // "Team" option for group mistakes
                    SelectableChip(
                        title: "Team",
                        isSelected: deduction.isGroupMistake,
                        action: { onUpdate(nil, nil, true, nil, nil) }
                    )

                    ForEach(athletes, id: \.objectID) { athlete in
                        SelectableChip(
                            title: athlete.name ?? "?",
                            isSelected: deduction.athlete?.objectID == athlete.objectID,
                            action: { onUpdate(athlete, nil, false, nil, nil) }
                        )
                    }
                }
            }
        }
    }

    private var whatSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("What happened?")
                .font(.caption)
                .foregroundColor(.secondary)

            let applicableTypes = DeductionLogic.availableMistakeTypes(
                from: PerformanceStatus.allCases,
                filterBy: skill,
                exclude: [.hit, .notAttempted, .missedSkill]
            ).filter { $0.recommendedDeduction > 0 }

            MistakeTypeSelector(
                selection: Binding(
                    get: { deduction.mistakeType },
                    set: { newType in
                         onUpdate(nil, nil, nil, newType, nil)
                    }
                ),
                availableTypes: applicableTypes,
                style: .card,
                layout: .grid(columns: [GridItem(.flexible()), GridItem(.flexible())]),
                showPoints: true
            )
        }
    }

    private var selectionSummary: some View {
        HStack {
            if let athlete = deduction.athlete {
                Text(athlete.name ?? "Athlete")
                    .font(.caption)
                    .fontWeight(.medium)
            } else if let group = deduction.stuntGroup {
                Text(group.name ?? "Group")
                    .font(.caption)
                    .fontWeight(.medium)
            } else if deduction.isGroupMistake {
                Text("Group/Team")
                    .font(.caption)
                    .fontWeight(.medium)
            }

            if let type = deduction.mistakeType {
                Text("•")
                    .foregroundColor(.secondary)
                Text(type.rawValue)
                    .font(.caption)
                    .foregroundColor(type.color)
                Text("•")
                    .foregroundColor(.secondary)
                Text("-\(String(format: "%.2f", type.recommendedDeduction))")
                    .font(.caption)
                    .foregroundColor(.red)
            }
        }
        .padding(AppConfiguration.UI.smallPadding)
        .background(Color(.systemGray6))
        .cornerRadius(AppConfiguration.UI.smallCornerRadius)
    }
}

// MARK: - Supporting Views

private struct SelectableChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.caption)
                .fontWeight(isSelected ? .semibold : .regular)
                .foregroundColor(isSelected ? .white : .primary)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(isSelected ? Color.blue : Color(.systemGray5))
                .cornerRadius(AppConfiguration.UI.largeCornerRadius)
        }
        .buttonStyle(.plain)
    }
}

