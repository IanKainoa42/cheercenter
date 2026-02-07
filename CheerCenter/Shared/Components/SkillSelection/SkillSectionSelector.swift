import CoreData
import SwiftUI

/// A component that displays a section of skills, allowing selection and optional expansion.
/// Supports both simple (Run-Thru) and detailed (Add Practice Session) modes.
struct SkillSectionSelector: View {
    // MARK: - Required Properties

    let sectionName: String
    let skills: [Skill]

    // MARK: - Selection State

    @Binding var selectedSkills: Set<Skill>

    // MARK: - Configuration Options

    // Simple Mode Options
    var excludedSkills: Set<Skill> = []

    // Detailed Mode Options
    var showDetails: Bool = false
    var attemptedStuntGroups: Binding<[Skill: Set<StuntGroup>]>?
    var attendanceStatuses: [Athlete: AttendanceStatus]?

    // Expansion State
    @Binding var expandedSections: Set<String>

    // Skill Expansion State (Detailed Mode) - Managed internally if not provided
    @State private var localExpandedSkills: Set<Skill> = []

    // Stunt Group Expansion State (Detailed Mode) - Managed internally if not provided
    @State private var localExpandedStuntGroups: Set<StuntGroup> = []

    // Callbacks
    var onToggleSection: (() -> Void)?
    var onToggleSkill: ((Skill) -> Void)?

    // MARK: - Computed Properties

    private var isExpanded: Bool {
        expandedSections.contains(sectionName)
    }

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

    private var isSectionSelected: Bool {
        // Same as allSelected, but used for detailed mode button logic
        skills.allSatisfy { selectedSkills.contains($0) }
    }

    // MARK: - Body

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Section Header
            HStack {
                Button(action: toggleSectionExpansion) {
                    HStack(spacing: 4) {
                        Image(systemName: isExpanded ? "chevron.down" : "chevron.right")
                            .font(.caption)
                            .foregroundColor(.secondary)

                        Text(sectionName)
                            .font(.subheadline)
                            .fontWeight(.medium)
                            .foregroundColor(.primary)
                    }
                }
                .buttonStyle(PlainButtonStyle())

                Spacer()

                // Stats / Count (Simple Mode)
                if !showDetails {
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
                    .padding(.trailing, 8)
                }

                // Section Selection Toggle
                if showDetails {
                    // Detailed Mode: Text Button
                    Button(action: toggleSectionSelection) {
                        Text(isSectionSelected ? "Deselect" : "Select")
                            .font(.caption)
                            .fontWeight(.medium)
                            .foregroundColor(.blue)
                    }
                    .buttonStyle(PlainButtonStyle())
                } else {
                    // Simple Mode: Checkmark Circle
                    Button(action: toggleSectionSelection) {
                        Image(systemName: allSelected ? "checkmark.circle.fill" : "circle")
                            .foregroundColor(allSelected ? .blue : .secondary)
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            }
            .padding(.vertical, 10)
            .padding(.horizontal, 12)
            .background(Color(.systemGray6)) // Or customize based on mode?
            .cornerRadius(8)
            // In simple mode, RunThruSetupView made the whole header tappable to expand.
            // Here we have separate buttons.
            // Maybe add background tap to expand?
            .onTapGesture {
                toggleSectionExpansion()
            }

            // Skills List
            if isExpanded {
                VStack(spacing: showDetails ? 0 : 4) {
                    ForEach(skills, id: \.objectID) { skill in
                        UnifiedSelectableSkillRow(
                            skill: skill,
                            isSelected: selectedSkills.contains(skill),
                            onToggleSelection: { toggleSkillSelection(skill) },
                            isExcluded: excludedSkills.contains(skill),
                            showDetails: showDetails,
                            isExpanded: localExpandedSkills.contains(skill),
                            expandedStuntGroups: Binding(
                                get: { localExpandedStuntGroups },
                                set: { localExpandedStuntGroups = $0 }
                            ),
                            attemptedStuntGroups: bindingForStuntGroups(skill),
                            attendanceStatuses: attendanceStatuses,
                            onToggleExpansion: { toggleSkillExpansion(skill) }
                        )

                        if showDetails {
                            Divider()
                        }
                    }
                }
                .padding(.leading, showDetails ? 0 : 20)
                .padding(.top, 8)
            }
        }
    }

    // MARK: - Helpers

    private func toggleSectionExpansion() {
        if expandedSections.contains(sectionName) {
            expandedSections.remove(sectionName)
        } else {
            expandedSections.insert(sectionName)
        }
    }

    private func toggleSectionSelection() {
        if let onToggleSection = onToggleSection {
            onToggleSection()
        } else {
            if isSectionSelected {
                skills.forEach { selectedSkills.remove($0) }
            } else {
                skills.filter { !excludedSkills.contains($0) }.forEach { selectedSkills.insert($0) }
            }
        }
    }

    private func toggleSkillSelection(_ skill: Skill) {
        if let onToggleSkill = onToggleSkill {
            onToggleSkill(skill)
        } else {
            if selectedSkills.contains(skill) {
                selectedSkills.remove(skill)
            } else {
                selectedSkills.insert(skill)
            }
        }
    }

    private func toggleSkillExpansion(_ skill: Skill) {
        if localExpandedSkills.contains(skill) {
            localExpandedSkills.remove(skill)
        } else {
            localExpandedSkills.insert(skill)
        }
    }

    private func bindingForStuntGroups(_ skill: Skill) -> Binding<Set<StuntGroup>>? {
        guard let attempted = attemptedStuntGroups else { return nil }

        return Binding(
            get: { attempted.wrappedValue[skill] ?? [] },
            set: { newSet in
                if newSet.isEmpty {
                    attempted.wrappedValue.removeValue(forKey: skill)
                } else {
                    attempted.wrappedValue[skill] = newSet
                }
            }
        )
    }
}
