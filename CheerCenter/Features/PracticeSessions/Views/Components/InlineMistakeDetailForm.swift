import SwiftUI

struct InlineMistakeDetailForm: View {
    let mistake: PartialMistakeReport
    let attendanceStatuses: [Athlete: AttendanceStatus]
    let allSkills: [Skill]?
    let onSave: (PerformanceStatus?, Athlete?, StuntGroup?, Skill?) -> Void
    let onDelete: () -> Void
    let onCollapse: () -> Void

    @State private var selectedMistakeType: PerformanceStatus = .multipleIssues // Default if nil, or handle in init
    @State private var selectedAthlete: Athlete?
    @State private var selectedStuntGroup: StuntGroup?
    @State private var selectedSkill: Skill?

    // Internal flags to track if we have initialized state
    @State private var hasInitialized = false

    var body: some View {
        DeductionEditorView(
            type: Binding(
                get: { selectedMistakeType },
                set: { newValue in
                    selectedMistakeType = newValue
                    save()
                }
            ),
            athlete: Binding(
                get: { selectedAthlete },
                set: { newValue in
                    selectedAthlete = newValue
                    save()
                }
            ),
            group: Binding(
                get: { selectedStuntGroup },
                set: { newValue in
                    selectedStuntGroup = newValue
                    save()
                }
            ),
            skill: Binding(
                get: { selectedSkill },
                set: { newValue in
                    selectedSkill = newValue
                    save()
                }
            ),
            amount: .constant(selectedMistakeType.recommendedDeduction), // Read-only or ignored since showAmount is false
            notes: .constant(""), // Ignored since showNotes is false
            availableTypes: availableMistakeTypes,
            availableAthletes: availableAthletes,
            availableGroups: availableStuntGroups,
            availableSkills: availableSkills,
            showAmount: false,
            showNotes: false,
            showHeader: true,
            title: "Add Details",
            onDelete: onDelete,
            onDone: onCollapse
        )
        .onAppear {
            initializeState()
        }
        .onChange(of: mistake.mistakeType) { newValue in
            if let newValue, newValue != selectedMistakeType {
                selectedMistakeType = newValue
            }
        }
        // We might need to sync other props if they change externally
    }

    private func initializeState() {
        if let type = mistake.mistakeType {
            selectedMistakeType = type
        } else {
             // If mistake has no type, maybe default to something reasonable?
             // Or we rely on the default property value.
             // If the mistake is new, it might be empty.
             // But DeductionEditorView expects non-optional type binding for now?
             // No, I updated DeductionEditorView to require non-optional Binding<PerformanceStatus>.
             // I should probably pick a default like .hit or .multipleIssues or whatever makes sense.
             // But wait, if I default to .multipleIssues, it saves it immediately?
             // save() is called in setter. initializeState sets State directly, no setter.
        }

        selectedAthlete = mistake.athlete
        selectedStuntGroup = mistake.stuntGroup
        selectedSkill = mistake.skill
        hasInitialized = true
    }

    private var availableMistakeTypes: [PerformanceStatus] {
        // If we have a skill, filter by applicable types
        if let skillType = skillType {
            return PerformanceStatus.allCases.filter { status in
                status != .hit && status != .notAttempted
                    && status.applicableSkillTypes.contains(skillType)
            }
        }
        // Otherwise show all mistake types
        return PerformanceStatus.allCases.filter { status in
            status != .hit && status != .notAttempted
        }
    }

    private var skillType: SkillType? {
        guard let skill = selectedSkill else { return nil }
        return SkillType.type(for: skill)
    }

    private var availableAthletes: [Athlete] {
        if let skill = selectedSkill,
            let athletesSet = skill.athletes as? Set<Athlete> {
            return Array(athletesSet)
                .filter { attendanceStatuses[$0] == .present }
                .sorted {
                    AthleteNameFormatter.fullName(for: $0) < AthleteNameFormatter.fullName(for: $1)
                }
        }
        return []
    }

    private var availableStuntGroups: [StuntGroup] {
        if let skill = selectedSkill,
            let groupsSet = skill.stuntGroups as? Set<StuntGroup> {
            return Array(groupsSet)
                .sorted { ($0.name ?? "") < ($1.name ?? "") }
        }
        guard let allSkills = allSkills else { return [] }
        let allGroupsSet = Set(
            allSkills.compactMap { skill in
                skill.stuntGroups as? Set<StuntGroup>
            }.flatMap { $0 })
        return Array(allGroupsSet)
            .filter { group in
                let members = getStuntGroupMembers(group)
                return members.allSatisfy { athlete in
                    attendanceStatuses[athlete] == .present
                }
            }
            .sorted { ($0.name ?? "") < ($1.name ?? "") }
    }

    private var availableSkills: [Skill] {
        // Return all available skills to pick from if we want to change the skill
        return allSkills ?? []
    }

    private func save() {
        // Only save if initialized to avoid overwriting with defaults during init?
        guard hasInitialized else { return }
        onSave(selectedMistakeType, selectedAthlete, selectedStuntGroup, selectedSkill)
    }
}
