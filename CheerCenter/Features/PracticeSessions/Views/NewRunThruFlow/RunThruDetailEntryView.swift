//
//  RunThruDetailEntryView.swift
//  CheerCenter
//
//  Created by Ian Richardson on 2/2/26.
//

import CheerRulesKit
import SwiftUI

/// Phase 3: Detail entry screen for post-routine issue documentation
/// Shows all deductions for a skill on one screen for efficiency
struct RunThruDetailEntryView: View {
    @ObservedObject var viewModel: NewRunThruViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var showingSkipConfirmation = false
    @State private var showingDiscardAlert = false
    @State private var showingDeleteConfirmation = false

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
            ToolbarItem(placement: .navigation) {
                Button(action: {
                    if viewModel.currentSkillIndex > 0 {
                        viewModel.previousSkill()
                    } else {
                        viewModel.goBack()
                    }
                }) {
                    HStack(spacing: 4) {
                        Image(systemName: "chevron.left")
                            .accessibilityHidden(true)
                        Text(viewModel.currentSkillIndex > 0 ? "Previous" : "Recording")
                    }
                }
                .accessibilityLabel(viewModel.currentSkillIndex > 0 ? "Previous Skill" : "Back to Recording")
            }
            ToolbarItem(placement: .cancellationAction) {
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
                        .fill(AppConfiguration.Colors.primary)
                        .frame(width: geometry.size.width * progress, height: 8)
                        .animation(.spring(), value: viewModel.detailEntryProgress.current)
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
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Entry Progress")
        .accessibilityValue("Skill \(viewModel.detailEntryProgress.current) of \(viewModel.detailEntryProgress.total), \(viewModel.completedDeductionCount) of \(viewModel.totalDeductionCount) deductions filled")
        .accessibilityAddTraits(.updatesFrequently)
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
                    .tint(AppConfiguration.Colors.primary)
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
                .accessibilityLabel("Delete issue")
                .accessibilityHint("Removes this issue from the recording")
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
                    .accessibilityHidden(true)
                Text("Add Another Deduction")
            }
            .font(.subheadline)
            .foregroundColor(AppConfiguration.Colors.primary)
            .frame(maxWidth: .infinity)
            .padding()
            .background(AppConfiguration.Colors.primary.opacity(0.1))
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
                        .accessibilityHidden(true)
                    Text("Previous")
                }
                .font(.subheadline)
                .foregroundColor(AppConfiguration.Colors.primary)
            }
            .accessibilityLabel("Previous Skill")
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
            .accessibilityHint("Skips detailing this skill and logs it as multiple issues")

            Spacer()

            // Next/Done button
            if viewModel.currentSkillIndex < viewModel.skillIssues.count - 1 {
                Button(action: {
                    viewModel.nextSkill()
                }) {
                    HStack {
                        Text("Next Skill")
                        Image(systemName: "chevron.right")
                            .accessibilityHidden(true)
                    }
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(.white)
                    .padding(.horizontal, AppConfiguration.UI.largePadding)
                    .padding(.vertical, AppConfiguration.UI.smallPadding)
                    .background(viewModel.currentSkillIssue?.isComplete == true ? AppConfiguration.Colors.primary : Color.gray)
                    .cornerRadius(AppConfiguration.UI.largeCornerRadius)
                }
                .accessibilityHint("Saves current details and moves to the next skill")
            } else {
                Button(action: {
                    viewModel.proceedToSummary()
                }) {
                    HStack {
                        Text("Review")
                        Image(systemName: "checkmark")
                            .accessibilityHidden(true)
                    }
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(.white)
                    .padding(.horizontal, AppConfiguration.UI.largePadding)
                    .padding(.vertical, AppConfiguration.UI.smallPadding)
                    .background(Color.green)
                    .cornerRadius(AppConfiguration.UI.largeCornerRadius)
                }
                .accessibilityHint("Saves details and proceeds to the run-through summary")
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

    // Local state to buffer updates and support DeductionEditorView's sequential bindings
    @State private var localAthlete: Athlete?
    @State private var localGroup: StuntGroup?
    @State private var localIsGroupMistake: Bool = false
    @State private var localType: PerformanceStatus? // Optional to match binding
    @State private var localAmount: Double = 0.0
    @State private var localNotes: String = ""

    private var applicableTypes: [PerformanceStatus] {
        DeductionLogic.availableMistakeTypes(
            from: PerformanceStatus.allCases,
            filterBy: skill,
            exclude: [.hit, .notAttempted, .missedSkill]
        ).filter { $0.recommendedDeduction > 0 }
    }

    private var cardAthletes: [Athlete] {
        isStuntSkill ? [] : athletes
    }

    private var cardGroups: [StuntGroup] {
        isStuntSkill ? stuntGroups : []
    }

    private var copyPreviousAction: (() -> Void)? {
        (canCopyPrevious && !deduction.isComplete) ? onCopyPrevious : nil
    }

    private var cardView: some View {
        CollapsibleDeductionCard(
            type: $localType,
            athlete: $localAthlete,
            group: $localGroup,
            skill: Binding<Skill?>.constant(skill),
            amount: $localAmount,
            notes: $localNotes,
            isGroupMistake: $localIsGroupMistake,
            isExpanded: $isExpanded,
            title: "Deduction \(index + 1)",
            availableTypes: applicableTypes,
            availableAthletes: cardAthletes,
            availableGroups: cardGroups,
            availableSkills: [Skill](),
            inputStyle: .chips,
            showAmount: false,
            isComplete: deduction.isComplete,
            canDelete: canRemove,
            onDelete: onRemove,
            onCopyPrevious: copyPreviousAction
        )
    }

    var body: some View {
        cardView
        .onAppear { syncFromSource() }
        .onChange(of: deduction) { _, _ in syncFromSource() }
        .onChange(of: localAthlete) { _, _ in pushUpdate() }
        .onChange(of: localGroup) { _, _ in pushUpdate() }
        .onChange(of: localIsGroupMistake) { _, _ in pushUpdate() }
        .onChange(of: localType) { _, _ in pushUpdate() }
        .onChange(of: localNotes) { _, _ in pushUpdate() }
    }

    private func syncFromSource() {
        if localAthlete?.id != deduction.athlete?.id {
             localAthlete = deduction.athlete
        }
        if localGroup?.id != deduction.stuntGroup?.id {
             localGroup = deduction.stuntGroup
        }
        if localIsGroupMistake != deduction.isGroupMistake {
             localIsGroupMistake = deduction.isGroupMistake
        }
        if localType != deduction.mistakeType {
             localType = deduction.mistakeType ?? .multipleIssues
        }
        // Sync amount if it's vastly different (floating point check)
        let dedAmount = deduction.mistakeType?.recommendedDeduction ?? 0.0
        if abs(localAmount - dedAmount) > 0.001 {
             localAmount = dedAmount
        }
        if localNotes != deduction.notes {
             localNotes = deduction.notes
        }
    }

    private func pushUpdate() {
        // Only push if something actually changed from the source of truth to avoid loops
        let currentNotes = deduction.notes

        if localAthlete?.id != deduction.athlete?.id ||
           localGroup?.id != deduction.stuntGroup?.id ||
           localIsGroupMistake != deduction.isGroupMistake ||
           localType != deduction.mistakeType ||
           localNotes != currentNotes {

            onUpdate(localAthlete, localGroup, localIsGroupMistake, localType, localNotes)
        }
    }
}
