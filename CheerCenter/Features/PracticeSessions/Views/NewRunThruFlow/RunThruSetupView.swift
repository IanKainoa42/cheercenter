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

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                presetSection
                athleteAvailabilitySection
                skillSelectionSection
                startButton
            }
            .padding()
        }
        .navigationTitle("Run-Thru Setup")
        .navigationBarTitleDisplayMode(.inline)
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
                        action: { viewModel.selectPreset(preset) }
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
                Text("No athletes on team")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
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
                SkillSectionSelector(
                    sectionName: section,
                    skills: viewModel.skills(inSection: section),
                    selectedSkills: $viewModel.selectedSkills,
                    excludedSkills: viewModel.autoExcludedSkills,
                    isExpanded: viewModel.expandedSections.contains(section),
                    onToggleSectionExpansion: {
                        if viewModel.expandedSections.contains(section) {
                            viewModel.expandedSections.remove(section)
                        } else {
                            viewModel.expandedSections.insert(section)
                        }
                    },
                    onToggleSkill: { viewModel.toggleSkill($0) },
                    onToggleSection: { viewModel.toggleSection(section) }
                )
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(AppConfiguration.UI.cardCornerRadius)
    }

    // MARK: - Start Button

    private var startButton: some View {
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
