import CheerRulesKit
import SwiftUI

struct CompetitionDeductionForm: View {
    @Binding var deduction: CompetitionViewModel.DeductionFormData
    // These are the FULL lists passed from the ViewModel (Team context)
    let availableAthletes: [Athlete]
    let availableStuntGroups: [StuntGroup]
    let availableSkills: [Skill]
    let onDelete: () -> Void

    // MARK: - Filtered Logic using DeductionLogic

    private var filteredAthletes: [Athlete] {
        DeductionLogic.availableAthletes(
            from: availableAthletes,
            filterBy: deduction.skill,
            filterBy: deduction.stuntGroup
            // No attendance filter in Competition mode (assume all present)
        )
    }

    private var filteredStuntGroups: [StuntGroup] {
        DeductionLogic.availableStuntGroups(
            from: availableStuntGroups,
            filterBy: deduction.skill
        )
    }

    private var filteredMistakeTypes: [PerformanceStatus] {
        DeductionLogic.availableMistakeTypes(
            from: PerformanceStatus.allCases,
            filterBy: deduction.skill,
            exclude: [.hit, .notAttempted, .missedSkill]
        )
    }

    var body: some View {
        CollapsibleDeductionCard(
            type: Binding(
                get: { deduction.performanceStatus },
                set: { if let v = $0 { deduction.performanceStatus = v } }
            ),
            athlete: $deduction.athlete,
            group: $deduction.stuntGroup,
            skill: $deduction.skill,
            amount: $deduction.amount,
            notes: $deduction.notes,
            isExpanded: $deduction.isExpanded,
            title: deduction.performanceStatus.rawValue,
            availableTypes: filteredMistakeTypes,
            availableAthletes: filteredAthletes,
            availableGroups: filteredStuntGroups,
            availableSkills: availableSkills,
            inputStyle: .pickers,
            onDelete: onDelete
        )
    }
}
