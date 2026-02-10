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
        }

        selectedAthlete = mistake.athlete
        selectedStuntGroup = mistake.stuntGroup
        selectedSkill = mistake.skill
        hasInitialized = true
    }

    private var availableMistakeTypes: [PerformanceStatus] {
        DeductionLogic.availableMistakeTypes(
            from: PerformanceStatus.allCases,
            filterBy: selectedSkill,
            exclude: [.hit, .notAttempted]
        )
    }

    private var availableAthletes: [Athlete] {
        // If a skill is selected, we filter by it.
        // If NOT selected, we want to allow selecting ANY present athlete.
        // To do this, we need the "universe" of athletes.
        // We can get this from attendanceStatuses keys.
        let universe = Array(attendanceStatuses.keys)

        // However, InlineMistakeDetailForm historically returned [] if no skill selected.
        // We preserve that behavior if needed, or upgrade it.
        // Assuming upgrade is good, but let's check strict "No Skill" behavior.
        // If skill is nil, DeductionLogic returns universe (filtered by attendance).
        // Let's stick to the upgraded logic (allow athlete selection without skill).

        // Wait, if we want to mimic strict "No Skill -> Empty" behavior:
        if selectedSkill == nil { return [] }

        return DeductionLogic.availableAthletes(
            from: universe,
            filterBy: selectedSkill,
            filterBy: selectedStuntGroup,
            attendanceFilter: { attendanceStatuses[$0] == .present }
        )
    }

    private var availableStuntGroups: [StuntGroup] {
        // Universe of groups comes from allSkills if not easily available.
        // Or maybe we can get it from attendanceStatuses keys if we had access to their groups? No.
        guard let allSkills = allSkills else { return [] }

        // Compute universe of groups
        let universe = Array(Set(allSkills.compactMap { $0.stuntGroups as? Set<StuntGroup> }.flatMap { $0 }))

        return DeductionLogic.availableStuntGroups(
            from: universe,
            filterBy: selectedSkill,
            attendanceFilter: { attendanceStatuses[$0] == .present }
        )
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
