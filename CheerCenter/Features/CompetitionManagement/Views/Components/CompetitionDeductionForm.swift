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
        VStack(alignment: .leading, spacing: 12) {
            // Header
            HStack {
                Label(deduction.performanceStatus.rawValue, systemImage: deduction.performanceStatus.iconName)
                    .font(.headline)
                    .foregroundColor(deduction.performanceStatus.color)

                Spacer()

                Button(action: {
                    withAnimation {
                        deduction.isExpanded.toggle()
                    }
                }) {
                    Image(systemName: "chevron.up")
                        .rotationEffect(.degrees(deduction.isExpanded ? 0 : 180))
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
                .padding(.horizontal, AppConfiguration.UI.smallPadding)

                Button(action: onDelete) {
                    Image(systemName: "trash")
                        .foregroundColor(.red)
                }
                .buttonStyle(.plain)
            }

            if deduction.isExpanded {
                DeductionEditorView(
                    type: $deduction.performanceStatus,
                    athlete: $deduction.athlete,
                    group: $deduction.stuntGroup,
                    skill: $deduction.skill,
                    amount: $deduction.amount,
                    notes: $deduction.notes,
                    availableTypes: filteredMistakeTypes,
                    availableAthletes: filteredAthletes,
                    availableGroups: filteredStuntGroups,
                    availableSkills: availableSkills, // All skills are available to switch to
                    showAmount: true,
                    showNotes: true,
                    showHeader: false, // We render our own header
                    onDelete: onDelete
                )
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(AppConfiguration.UI.cardCornerRadius)
        .overlay(
            RoundedRectangle(cornerRadius: AppConfiguration.UI.cardCornerRadius)
                .stroke(deduction.performanceStatus.color.opacity(0.5), lineWidth: 1)
        )
    }
}
