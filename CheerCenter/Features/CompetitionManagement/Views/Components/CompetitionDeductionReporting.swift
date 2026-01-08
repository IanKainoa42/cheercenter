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
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(mistakeTypes, id: \.self) { mistakeType in
                        Button {
                            var newDeduction = CompetitionViewModel.DeductionFormData()
                            newDeduction.performanceStatus = mistakeType
                            newDeduction.amount = mistakeType.recommendedDeduction
                            onAdd(newDeduction)
                        } label: {
                            VStack(spacing: 4) {
                                Text(mistakeType.rawValue)
                                    .font(.caption)
                                    .fontWeight(.medium)
                                Text(String(format: "-%.2f", mistakeType.recommendedDeduction))
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(Color.red.opacity(0.1))
                            .foregroundColor(.red)
                            .cornerRadius(8)
                        }
                    }
                }
                .padding(.vertical, 4)
            }

            // List of reported deductions
            if deductions.isEmpty {
                Text("No deductions recorded")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .italic()
                    .padding(.vertical, 8)
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach($deductions) { $deduction in
                        CompetitionDeductionRow(
                            deduction: $deduction,
                            availableAthletes: availableAthletes,
                            availableStuntGroups: availableStuntGroups,
                            availableSkills: availableSkills,
                            onRemove: {
                                onRemove(deduction)
                            }
                        )
                    }
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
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
                    RoundedRectangle(cornerRadius: 8)
                        .fill(isComplete ? Color(.systemGray6) : Color.orange.opacity(0.1))
                )
            }

            // Expanded detail form
            if deduction.isExpanded {
                DeductionDetailForm(
                    deduction: $deduction,
                    availableAthletes: availableAthletes,
                    availableStuntGroups: availableStuntGroups,
                    availableSkills: availableSkills,
                    onDone: {
                        withAnimation {
                            deduction.isExpanded = false
                        }
                    }
                )
                .transition(.opacity.combined(with: .move(edge: .top)))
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
}

// MARK: - Deduction Detail Form

struct DeductionDetailForm: View {
    @Binding var deduction: CompetitionViewModel.DeductionFormData
    let availableAthletes: [Athlete]
    let availableStuntGroups: [StuntGroup]
    let availableSkills: [Skill]
    let onDone: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Skill picker
            VStack(alignment: .leading, spacing: 4) {
                Text("Skill (optional)")
                    .font(.caption)
                    .foregroundColor(.secondary)
                Picker("Skill", selection: $deduction.skill) {
                    Text("None").tag(nil as Skill?)
                    ForEach(availableSkills, id: \.objectID) { skill in
                        Text(skill.name ?? "Unknown").tag(skill as Skill?)
                    }
                }
                .pickerStyle(.menu)
            }

            // Athlete picker
            VStack(alignment: .leading, spacing: 4) {
                Text("Athlete (optional)")
                    .font(.caption)
                    .foregroundColor(.secondary)
                Picker("Athlete", selection: $deduction.athlete) {
                    Text("None").tag(nil as Athlete?)
                    ForEach(availableAthletes, id: \.objectID) { athlete in
                        Text(athlete.name ?? "Unknown").tag(athlete as Athlete?)
                    }
                }
                .pickerStyle(.menu)
            }

            // Stunt Group picker
            VStack(alignment: .leading, spacing: 4) {
                Text("Stunt Group (optional)")
                    .font(.caption)
                    .foregroundColor(.secondary)
                Picker("Stunt Group", selection: $deduction.stuntGroup) {
                    Text("None").tag(nil as StuntGroup?)
                    ForEach(availableStuntGroups, id: \.objectID) { group in
                        Text(group.name ?? "Unknown").tag(group as StuntGroup?)
                    }
                }
                .pickerStyle(.menu)
            }

            // Notes
            TextField("Notes (optional)", text: $deduction.notes)
                .textFieldStyle(.roundedBorder)

            Button("Done") {
                onDone()
            }
            .buttonStyle(.borderedProminent)
            .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(8)
    }
}
