import CheerRulesKit
import SwiftUI

struct InlineMistakeDetailForm: View {
    let mistake: PartialMistakeReport
    let attendanceStatuses: [Athlete: AttendanceStatus]
    let allSkills: [Skill]?
    var allStuntGroups: [StuntGroup]?  // Optional for backward compatibility but should be provided
    let onSave: (PerformanceStatus?, Athlete?, StuntGroup?, Skill?) -> Void
    let onDelete: () -> Void
    let onCollapse: () -> Void

    @State private var selectedMistakeType: PerformanceStatus = .multipleIssues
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
                    if let newValue {
                        selectedMistakeType = newValue
                        save()
                    }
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
            amount: .constant(selectedMistakeType.recommendedDeduction),  // Read-only or ignored since showAmount is false
            notes: .constant(""),  // Ignored since showNotes is false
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
        .onChange(of: mistake.mistakeType) { _, newValue in
            if let newValue, newValue != selectedMistakeType {
                selectedMistakeType = newValue
            }
        }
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
        // Universe of athletes comes from attendanceStatuses keys
        let universe = Array(attendanceStatuses.keys)

        return DeductionLogic.availableAthletes(
            from: universe,
            filterBy: selectedSkill,
            filterBy: selectedStuntGroup,
            attendanceFilter: { attendanceStatuses[$0] == .present }
        )
    }

    private var availableStuntGroups: [StuntGroup] {
        // Use provided allStuntGroups or fallback to deriving from skills
        let universe: [StuntGroup]
        if let provided = allStuntGroups {
            universe = provided
        } else if let allSkills = allSkills {
            universe = Array(
                // ⚡ Bolt: Use .lazy.compactMap().joined() instead of .compactMap().flatMap() to avoid
                // intermediate array allocations when flattening StuntGroup sets
                Set(allSkills.lazy.compactMap { $0.stuntGroups as? Set<StuntGroup> }.joined()))
        } else {
            universe = []
        }

        return DeductionLogic.availableStuntGroups(
            from: universe,
            filterBy: selectedSkill,
            attendanceFilter: { attendanceStatuses[$0] == .present }
        )
    }

    private var availableSkills: [Skill] {
        return allSkills ?? []
    }

    private func save() {
        guard hasInitialized else { return }
        onSave(selectedMistakeType, selectedAthlete, selectedStuntGroup, selectedSkill)
    }
}
