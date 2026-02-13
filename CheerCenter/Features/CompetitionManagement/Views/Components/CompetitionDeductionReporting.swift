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
                        CompetitionDeductionRow(
                            deduction: $deduction,
                            availableAthletes: availableAthletes,
                            availableStuntGroups: availableStuntGroups,
                            availableSkills: availableSkills
                        ) {
                                onRemove(deduction)
                        }
                    }
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(AppConfiguration.UI.mediumCornerRadius)
    }
}

// MARK: - Competition Deduction Row

struct CompetitionDeductionRow: View {
    @Binding var deduction: CompetitionViewModel.DeductionFormData
    let availableAthletes: [Athlete]
    let availableStuntGroups: [StuntGroup]
    let availableSkills: [Skill]
    let onRemove: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            // Main row
            Button {
                withAnimation {
                    deduction.isExpanded.toggle()
                }
            } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 6) {
                            Text(deduction.performanceStatus.rawValue)
                                .font(.subheadline)
                                .fontWeight(.semibold)
                                .foregroundColor(.red)

                            if !isComplete {
                                Text("•")
                                    .foregroundColor(.orange)
                                Text("Add Details")
                                    .font(.caption2)
                                    .foregroundColor(.orange)
                                    .fontWeight(.medium)
                            }
                        }

                        if isComplete {
                            detailText
                                .font(.caption)
                                .foregroundColor(.secondary)
                        } else {
                            Text("Tap to add details")
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .italic()
                        }
                    }

                    Spacer()

                    VStack(alignment: .trailing, spacing: 4) {
                        Text(String(format: "-%.2f", deduction.amount))
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .foregroundColor(.red)

                        Button(action: onRemove) {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(.red)
                                .font(.title3)
                        }
                    }
                }
                .padding(12)
                .background(
                    RoundedRectangle(cornerRadius: AppConfiguration.UI.smallCornerRadius)
                        .fill(isComplete ? Color(.systemGray6) : Color.orange.opacity(0.1))
                )
            }

            // Expanded detail form
            if deduction.isExpanded {
                DeductionEditorView(
                    type: $deduction.performanceStatus,
                    athlete: $deduction.athlete,
                    group: $deduction.stuntGroup,
                    skill: $deduction.skill,
                    amount: $deduction.amount,
                    notes: $deduction.notes,
                    availableTypes: availableMistakeTypes,
                    availableAthletes: filteredAthletes,
                    availableGroups: filteredStuntGroups,
                    availableSkills: availableSkills,
                    showAmount: true,
                    showNotes: true,
                    showHeader: false, // We use our own row header
                    onDelete: onRemove
                )
                .transition(.opacity.combined(with: .move(edge: .top)))
                .padding(.horizontal)
                .padding(.bottom)
                .background(Color(.systemGray6).opacity(0.5))
                .cornerRadius(AppConfiguration.UI.smallCornerRadius)
            }
        }
    }

    private var isComplete: Bool {
        deduction.skill != nil || deduction.athlete != nil || deduction.stuntGroup != nil
    }

    @ViewBuilder
    private var detailText: some View {
        if let skill = deduction.skill {
            Text(skill.name ?? "Unknown Skill")
        } else if let group = deduction.stuntGroup {
            Text(group.name ?? "Stunt Group")
        } else if let athlete = deduction.athlete {
            Text(athlete.name ?? "Athlete")
        } else {
            Text("Generic")
        }
    }

    // MARK: - Deduction Logic Helpers

    private var availableMistakeTypes: [PerformanceStatus] {
        DeductionLogic.availableMistakeTypes(
            from: PerformanceStatus.allCases,
            filterBy: deduction.skill,
            exclude: [.hit, .notAttempted]
        )
    }

    private var filteredAthletes: [Athlete] {
        DeductionLogic.availableAthletes(
            from: availableAthletes,
            filterBy: deduction.skill,
            filterBy: deduction.stuntGroup
        )
    }

    private var filteredStuntGroups: [StuntGroup] {
        DeductionLogic.availableStuntGroups(
            from: availableStuntGroups,
            filterBy: deduction.skill
        )
    }
}
