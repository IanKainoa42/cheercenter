import SwiftUI

struct CompetitionDeductionForm: View {
    @Binding var deduction: CompetitionViewModel.DeductionFormData
    let availableAthletes: [Athlete]
    let availableStuntGroups: [StuntGroup]
    let availableSkills: [Skill]
    let onDelete: () -> Void

    private var availableTypes: [PerformanceStatus] {
        PerformanceStatus.allCases.filter { status in
            status != .hit && status != .notAttempted && status != .missedSkill
        }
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
                    availableTypes: availableTypes,
                    availableAthletes: availableAthletes,
                    availableGroups: availableStuntGroups,
                    availableSkills: availableSkills,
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
