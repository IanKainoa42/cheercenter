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

            LazyVGrid(
                columns: [
                    GridItem(.flexible()),
                    GridItem(.flexible()),
                ], spacing: 12
            ) {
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
        .cornerRadius(AppConfiguration.UI.mediumCornerRadius)
    }

    // MARK: - Athlete Availability Section

    private var athleteAvailabilitySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Athlete Availability")
                    .font(.headline)
                    .foregroundColor(.secondary)

                Spacer()

                let unavailableCount = viewModel.athleteAvailability.values.filter {
                    !$0.isAvailableForAttempt
                }.count
                if unavailableCount > 0 {
                    Text("\(unavailableCount) out")
                        .font(.caption)
                        .foregroundColor(.orange)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.orange.opacity(0.2))
                        .cornerRadius(AppConfiguration.UI.smallCornerRadius)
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
        .cornerRadius(AppConfiguration.UI.mediumCornerRadius)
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
                SkillSectionSelector(
                    section: section,
                    skills: viewModel.skills(inSection: section),
                    selectedSkills: $viewModel.selectedSkills,
                    excludedSkills: viewModel.autoExcludedSkills,
                    isExpanded: viewModel.expandedSections.contains(section),
                    expandedSkills: nil,  // Simple mode
                    expandedStuntGroups: nil,  // Simple mode
                    attemptedStuntGroups: nil,  // Simple mode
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
        .cornerRadius(AppConfiguration.UI.mediumCornerRadius)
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
                Text("Select skills above to begin recording")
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
            .cornerRadius(AppConfiguration.UI.mediumCornerRadius)
            .overlay(
                RoundedRectangle(cornerRadius: AppConfiguration.UI.mediumCornerRadius)
                    .stroke(isSelected ? Color.blue : Color.clear, lineWidth: 2)
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(preset.rawValue)
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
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
                            .foregroundColor(
                                status == availabilityStatus ? .white : availabilityStatus.tint
                            )
                            .background(
                                status == availabilityStatus ? availabilityStatus.tint : Color.clear
                            )
                            .cornerRadius(AppConfiguration.UI.smallCornerRadius)
                            .overlay(
                                RoundedRectangle(
                                    cornerRadius: AppConfiguration.UI.smallCornerRadius
                                )
                                .stroke(availabilityStatus.tint, lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(availabilityStatus.rawValue) for \(athlete.name ?? "Unknown Athlete")")
                    .accessibilityAddTraits(status == availabilityStatus ? [.isSelected] : [])
                }
            }
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 12)
        .background(Color(.systemGray6))
        .cornerRadius(AppConfiguration.UI.smallCornerRadius)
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
            .cornerRadius(AppConfiguration.UI.mediumCornerRadius)
            .shadow(
                color: AppConfiguration.UI.Shadow.color,
                radius: AppConfiguration.UI.Shadow.radius,
                x: AppConfiguration.UI.Shadow.x,
                y: AppConfiguration.UI.Shadow.y
            )
            .padding(.top, 20)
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
