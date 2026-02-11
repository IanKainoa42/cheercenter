//
//  RunThruSetupView.swift
//  CheerCenter
//
//  Created by Ian Richardson on 2/2/26.
//

import SwiftUI

/// Phase 1: Setup screen for the new run-thru flow
/// Provides quick presets, skill selection, and athlete availability management
struct RunThruSetupView: View {
    @ObservedObject var viewModel: NewRunThruViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var feedbackMessage: String?
    @State private var feedbackTask: DispatchWorkItem?

    var body: some View {
        ZStack(alignment: .top) {
            ScrollView {
                VStack(spacing: 20) {
                    presetSection
                    athleteAvailabilitySection
                    skillSelectionSection
                    startButton
                }
                .padding()
            }

            if let message = feedbackMessage {
                ToastView(message: message)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .zIndex(1)
            }
        }
        .navigationTitle("Session Setup")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") {
                    dismiss()
                }
            }
        }
    }

    private func showFeedback(_ message: String) {
        feedbackTask?.cancel()

        withAnimation {
            feedbackMessage = message
        }

        UIAccessibility.post(notification: .announcement, argument: message)

        let task = DispatchWorkItem {
            withAnimation {
                feedbackMessage = nil
            }
        }
        feedbackTask = task
        DispatchQueue.main.asyncAfter(deadline: .now() + 2, execute: task)
    }

    // MARK: - Preset Section

    private var presetSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Quick Select")
                .font(.headline)
                .foregroundColor(.secondary)

            LazyVGrid(columns: [
                GridItem(.flexible()),
                GridItem(.flexible())
            ], spacing: 12) {
                ForEach(RunThruPreset.allCases.filter { $0 != .custom }) { preset in
                    PresetButton(
                        preset: preset,
                        isSelected: viewModel.selectedPreset == preset,
                        action: {
                            viewModel.selectPreset(preset)
                            showFeedback("Applied \(preset.rawValue) preset")
                        }
                    )
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(AppConfiguration.UI.cardCornerRadius)
    }

    // MARK: - Athlete Availability Section

    private var athleteAvailabilitySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Athlete Availability")
                    .font(.headline)
                    .foregroundColor(.secondary)

                Spacer()

                let unavailableCount = viewModel.athleteAvailability.values.filter { !$0.isAvailableForAttempt }.count
                if unavailableCount > 0 {
                    Text("\(unavailableCount) out")
                        .font(.caption)
                        .foregroundColor(.orange)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.orange.opacity(0.2))
                        .cornerRadius(8)
                }
            }

            if viewModel.teamAthletes.isEmpty {
                CompactEmptyStateView(message: "No athletes on team", style: .plain)
                    .padding()
            } else {
                LazyVStack(spacing: 8) {
                    ForEach(viewModel.teamAthletes, id: \.objectID) { athlete in
                        AthleteAvailabilityRow(
                            athlete: athlete,
                            status: viewModel.athleteAvailability[athlete] ?? .present,
                            excludedSkillCount: viewModel.autoExcludedSkills.filter { skill in
                                skillInvolvesAthlete(skill, athlete: athlete)
                            }.count,
                            onStatusChange: { status in
                                viewModel.setAthleteAvailability(athlete, status: status)
                            }
                        )
                    }
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(AppConfiguration.UI.cardCornerRadius)
    }

    // MARK: - Skill Selection Section

    private var skillSelectionSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Skills to Attempt")
                    .font(.headline)
                    .foregroundColor(.secondary)

                Spacer()

                let excludedCount = viewModel.autoExcludedSkills.count
                let attemptedCount = viewModel.attemptedSkills.count

                VStack(alignment: .trailing, spacing: 2) {
                    Text("\(attemptedCount) skills")
                        .font(.caption)
                        .fontWeight(.medium)
                    if excludedCount > 0 {
                        Text("(\(excludedCount) auto-excluded)")
                            .font(.caption2)
                            .foregroundColor(.orange)
                    }
                }
            }

            ForEach(viewModel.availableSections, id: \.self) { section in
                SectionSkillSelector(
                    section: section,
                    skills: viewModel.skills(inSection: section),
                    selectedSkills: viewModel.selectedSkills,
                    excludedSkills: viewModel.autoExcludedSkills,
                    isExpanded: viewModel.expandedSections.contains(section),
                    onToggleSection: { viewModel.toggleSection(section) },
                    onToggleSkill: { viewModel.toggleSkill($0) },
                    onToggleExpanded: {
                        if viewModel.expandedSections.contains(section) {
                            viewModel.expandedSections.remove(section)
                        } else {
                            viewModel.expandedSections.insert(section)
                        }
                    }
                )
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(AppConfiguration.UI.cardCornerRadius)
    }

    // MARK: - Start Button

    private var startButton: some View {
        VStack(spacing: 8) {
            Button(action: {
                viewModel.proceedToLiveRecording()
            }) {
                HStack {
                    Image(systemName: "play.fill")
                    Text("Start Recording")
                }
                .font(.headline)
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding()
                .background(viewModel.attemptedSkills.isEmpty ? Color.gray : Color.blue)
                .cornerRadius(AppConfiguration.UI.cardCornerRadius)
            }
            .disabled(viewModel.attemptedSkills.isEmpty)

            if viewModel.attemptedSkills.isEmpty {
                Text("Select skills or apply a preset to start")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
    }

    // MARK: - Helpers

    private func skillInvolvesAthlete(_ skill: Skill, athlete: Athlete) -> Bool {
        // Check direct assignment
        if let athletes = skill.athletes as? Set<Athlete>, athletes.contains(athlete) {
            return true
        }
        // Check stunt group assignment
        if let groups = skill.stuntGroups as? Set<StuntGroup> {
            for group in groups where group.allAthletes.contains(athlete) {
                return true
            }
        }
        return false
    }
}

// MARK: - Supporting Views

private struct PresetButton: View {
    let preset: RunThruPreset
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: preset.systemImage)
                    .font(.title2)
                Text(preset.rawValue)
                    .font(.subheadline)
                    .fontWeight(.medium)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .foregroundColor(isSelected ? .white : .primary)
            .background(isSelected ? Color.blue : Color(.systemGray6))
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isSelected ? Color.blue : Color.clear, lineWidth: 2)
            )
        }
        .buttonStyle(.plain)
    }
}

private struct AthleteAvailabilityRow: View {
    let athlete: Athlete
    let status: AttendanceStatus
    let excludedSkillCount: Int
    let onStatusChange: (AttendanceStatus) -> Void

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(athlete.name ?? "Unknown")
                    .font(.subheadline)
                    .fontWeight(.medium)

                if excludedSkillCount > 0 && !status.isAvailableForAttempt {
                    Text("\(excludedSkillCount) skills affected")
                        .font(.caption)
                        .foregroundColor(.orange)
                }
            }

            Spacer()

            HStack(spacing: 8) {
                ForEach(AttendanceStatus.allCases) { availabilityStatus in
                    Button(action: {
                        onStatusChange(availabilityStatus)
                    }) {
                        Text(availabilityStatus.shortLabel)
                            .font(.caption)
                            .fontWeight(.medium)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .foregroundColor(status == availabilityStatus ? .white : availabilityStatus.tint)
                            .background(status == availabilityStatus ? availabilityStatus.tint : Color.clear)
                            .cornerRadius(8)
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(availabilityStatus.tint, lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 12)
        .background(Color(.systemGray6))
        .cornerRadius(8)
    }
}

private struct SectionSkillSelector: View {
    let section: String
    let skills: [Skill]
    let selectedSkills: Set<Skill>
    let excludedSkills: Set<Skill>
    let isExpanded: Bool
    let onToggleSection: () -> Void
    let onToggleSkill: (Skill) -> Void
    let onToggleExpanded: () -> Void

    private var selectedCount: Int {
        skills.filter { selectedSkills.contains($0) && !excludedSkills.contains($0) }.count
    }

    private var totalCount: Int {
        skills.count
    }

    private var excludedCount: Int {
        skills.filter { excludedSkills.contains($0) }.count
    }

    private var allSelected: Bool {
        skills.allSatisfy { selectedSkills.contains($0) }
    }

    var body: some View {
        VStack(spacing: 0) {
            // Section header
            Button(action: onToggleExpanded) {
                HStack {
                    Image(systemName: isExpanded ? "chevron.down" : "chevron.right")
                        .font(.caption)
                        .foregroundColor(.secondary)

                    Text(section)
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.primary)

                    Spacer()

                    HStack(spacing: 4) {
                        Text("\(selectedCount)/\(totalCount)")
                            .font(.caption)
                            .foregroundColor(.secondary)

                        if excludedCount > 0 {
                            Text("(\(excludedCount) out)")
                                .font(.caption2)
                                .foregroundColor(.orange)
                        }
                    }

                    Button(action: onToggleSection) {
                        Image(systemName: allSelected ? "checkmark.circle.fill" : "circle")
                            .foregroundColor(allSelected ? .blue : .secondary)
                            .frame(width: 44, height: 44, alignment: .trailing)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
                .padding(.vertical, 10)
                .padding(.horizontal, 12)
                .background(Color(.systemGray6))
                .cornerRadius(8)
            }
            .buttonStyle(.plain)

            // Expanded skill list
            if isExpanded {
                VStack(spacing: 4) {
                    ForEach(skills, id: \.objectID) { skill in
                        SkillSelectionRow(
                            skill: skill,
                            isSelected: selectedSkills.contains(skill),
                            isExcluded: excludedSkills.contains(skill),
                            onToggle: { onToggleSkill(skill) }
                        )
                    }
                }
                .padding(.leading, 20)
                .padding(.top, 8)
            }
        }
    }
}

private struct ToastView: View {
    let message: String

    var body: some View {
        Text(message)
            .font(.subheadline)
            .fontWeight(.medium)
            .foregroundColor(Color(uiColor: .systemBackground))
            .padding(.vertical, 12)
            .padding(.horizontal, 16)
            .background(Color.primary.opacity(0.9))
            .cornerRadius(AppConfiguration.UI.cardCornerRadius)
            .shadow(
                color: AppConfiguration.UI.Shadow.color,
                radius: AppConfiguration.UI.Shadow.radius,
                x: AppConfiguration.UI.Shadow.x,
                y: AppConfiguration.UI.Shadow.y
            )
            .padding(.top, 20)
    }
}

private struct SkillSelectionRow: View {
    let skill: Skill
    let isSelected: Bool
    let isExcluded: Bool
    let onToggle: () -> Void

    var body: some View {
        Button(action: onToggle) {
            HStack {
                Text(skill.name ?? "Unknown")
                    .font(.subheadline)
                    .foregroundColor(isExcluded ? .secondary : .primary)
                    .strikethrough(isExcluded)

                Spacer()

                if isExcluded {
                    Text("Athlete out")
                        .font(.caption2)
                        .foregroundColor(.orange)
                } else {
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .foregroundColor(isSelected ? .blue : .secondary)
                }
            }
            .padding(.vertical, 6)
            .padding(.horizontal, 12)
            .background(isExcluded ? Color.orange.opacity(0.1) : Color.clear)
            .cornerRadius(6)
        }
        .buttonStyle(.plain)
        .disabled(isExcluded)
    }
}

// MARK: - AttendanceStatus Extension

extension AttendanceStatus {
    var shortLabel: String {
        switch self {
        case .present: return "In"
        case .missing: return "Out"
        case .injured: return "Hurt"
        }
    }
}
