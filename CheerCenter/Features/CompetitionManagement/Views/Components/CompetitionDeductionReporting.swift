import SwiftUI

// MARK: - Competition Deduction Reporting

/// Deduction reporting component for competitions (reuses RunThrus patterns)
struct CompetitionDeductionReporting: View {
    @Binding var deductions: [CompetitionViewModel.DeductionFormData]
    let availableAthletes: [Athlete]
    let availableStuntGroups: [StuntGroup]
    let availableSkills: [Skill]
    let onAdd: (CompetitionViewModel.DeductionFormData) -> Void
    let onRemove: (CompetitionViewModel.DeductionFormData) -> Void

    private var mistakeTypes: [PerformanceStatus] {
        [
            .buildingFall,
            .athleteFall,
            .majorBuildingFall,
            .majorAthleteFall,
            .buildingBobble,
            .missedSkill,
        ]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header with total
            HStack {
                Text("Deductions")
                    .font(.headline)
                    .fontWeight(.semibold)

                Spacer()

                if !deductions.isEmpty {
                    let totalDeduction = deductions.reduce(0.0) { $0 + $1.amount }
                    Text(String(format: "-%.2f pts", totalDeduction))
                        .font(.subheadline)
                        .foregroundColor(.red)
                        .fontWeight(.semibold)
                }
            }

            // Deduction type selector (horizontal scroll)
            MistakeTypeSelector(
                selection: .constant(nil),
                availableTypes: mistakeTypes,
                style: .card,
                showPoints: true
            ) { mistakeType in
                var newDeduction = CompetitionViewModel.DeductionFormData()
                newDeduction.performanceStatus = mistakeType
                newDeduction.amount = mistakeType.recommendedDeduction
                onAdd(newDeduction)
            }

            // List of reported deductions
            if deductions.isEmpty {
                CompactEmptyStateView(message: "No deductions recorded", style: .plain)
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach($deductions) { $deduction in
                        CompetitionDeductionForm(
                            deduction: $deduction,
                            availableAthletes: availableAthletes,
                            availableStuntGroups: availableStuntGroups,
                            availableSkills: availableSkills,
                            onDelete: {
                                onRemove($deduction.wrappedValue)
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
}
