//
//  SkillSectionSelector.swift
//  CheerCenter
//
//  Created for architectural standardization.
//

import CoreData
import SwiftUI

/// A reusable component for selecting skills within a section.
/// Replaces SectionSkillSelector (RunThru) and SkillTreeView (AddPracticeSession).
struct SkillSectionSelector: View {
    let sectionName: String
    let skills: [Skill]
    @Binding var selectedSkills: Set<Skill>

    // MARK: - Configuration Flags
    /// Set of skills that are unavailable/excluded (RunThru Mode)
    var excludedSkills: Set<Skill> = []

    /// Whether to show expansion details for skills (AddPracticeSession Mode)
    var showDetails: Bool = false

    /// Attendance status for detail views
    var attendanceStatuses: [Athlete: AttendanceStatus] = [:]

    // MARK: - Bindings for Detail Mode
    /// Binding for expanded stunt groups map (AddPracticeSession Mode)
    var expandedStuntGroups: Binding<[Skill: Set<StuntGroup>]>? = nil

    /// Binding for attempted stunt groups map (AddPracticeSession Mode)
    var attemptedStuntGroups: Binding<[Skill: Set<StuntGroup>]>? = nil

    /// Binding for set of expanded skills (AddPracticeSession Mode)
    var expandedSkills: Binding<Set<Skill>>? = nil

    // MARK: - Section Expansion State
    let isExpanded: Bool
    let onToggleSectionExpansion: () -> Void

    // MARK: - Optional Custom Actions
    /// Optional closure to override default toggle behavior (e.g. for analytics or side effects)
    var onToggleSkill: ((Skill) -> Void)? = nil

    /// Optional closure to override default section toggle behavior
    var onToggleSection: (() -> Void)? = nil

    // MARK: - Computed Properties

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
        // "All Selected" means all non-excluded skills are selected.
        // If there are no non-excluded skills, it returns true (trivial truth), or false?
        // Let's match RunThru logic.
        let availableSkills = skills.filter { !excludedSkills.contains($0) }
        return !availableSkills.isEmpty && availableSkills.allSatisfy { selectedSkills.contains($0) }
    }

    // MARK: - Body

    var body: some View {
        VStack(spacing: 0) {
            // Section Header
            Button(action: onToggleSectionExpansion) {
                HStack {
                    Image(systemName: isExpanded ? "chevron.down" : "chevron.right")
                        .font(.caption)
                        .foregroundColor(.secondary)

                    Text(sectionName)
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

                    // Section Selection Toggle
                    Button(action: {
                        if let customToggle = onToggleSection {
                            customToggle()
                        } else {
                            toggleSection()
                        }
                    }) {
                        Image(systemName: allSelected ? "checkmark.circle.fill" : "circle")
                            .foregroundColor(allSelected ? .blue : .secondary)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.vertical, 10)
                .padding(.horizontal, 12)
                .background(Color(.systemGray6))
                .cornerRadius(8)
            }
            .buttonStyle(.plain)

            // Expanded Skill List
            if isExpanded {
                VStack(spacing: 4) {
                    ForEach(skills, id: \.objectID) { skill in
                        UnifiedSelectableSkillRow(
                            skill: skill,
                            isSelected: selectedSkills.contains(skill),
                            isExcluded: excludedSkills.contains(skill),
                            showDetails: showDetails,
                            expandedStuntGroups: bindingForExpandedStuntGroups(skill),
                            attemptedStuntGroups: bindingForAttemptedStuntGroups(skill),
                            isExpanded: expandedSkills?.wrappedValue.contains(skill) ?? false,
                            attendanceStatuses: attendanceStatuses,
                            onToggleSelection: {
                                if let customToggle = onToggleSkill {
                                    customToggle(skill)
                                } else {
                                    toggleSkill(skill)
                                }
                            },
                            onToggleExpansion: {
                                toggleSkillExpansion(skill)
                            }
                        )

                        // Add divider if detailed view to separate clearer?
                        // RunThruSetup didn't have dividers. AddPracticeSession did.
                        if showDetails {
                            Divider()
                        }
                    }
                }
                .padding(.leading, showDetails ? 0 : 20) // Adjust indentation based on mode
                .padding(.top, 8)
            }
        }
    }

    // MARK: - Helpers

    private func toggleSkill(_ skill: Skill) {
        if selectedSkills.contains(skill) {
            selectedSkills.remove(skill)
        } else {
            selectedSkills.insert(skill)
        }
    }

    private func toggleSection() {
        if allSelected {
            // Deselect all
             let availableSkills = skills.filter { !excludedSkills.contains($0) }
             selectedSkills.subtract(availableSkills)
        } else {
            // Select all
            let availableSkills = skills.filter { !excludedSkills.contains($0) }
            selectedSkills.formUnion(availableSkills)
        }
    }

    private func toggleSkillExpansion(_ skill: Skill) {
        guard let binding = expandedSkills else { return }
        if binding.wrappedValue.contains(skill) {
            binding.wrappedValue.remove(skill)
        } else {
            binding.wrappedValue.insert(skill)
        }
    }

    // Helper to create binding for a specific skill's stunt groups
    private func bindingForExpandedStuntGroups(_ skill: Skill) -> Binding<Set<StuntGroup>>? {
        guard let binding = expandedStuntGroups else { return nil }
        return Binding(
            get: { binding.wrappedValue[skill] ?? [] },
            set: { binding.wrappedValue[skill] = $0 }
        )
    }

    private func bindingForAttemptedStuntGroups(_ skill: Skill) -> Binding<Set<StuntGroup>>? {
        guard let binding = attemptedStuntGroups else { return nil }
        return Binding(
            get: { binding.wrappedValue[skill] ?? [] },
            set: {
                if $0.isEmpty {
                    binding.wrappedValue.removeValue(forKey: skill)
                } else {
                    binding.wrappedValue[skill] = $0
                }
            }
        )
    }
}
