import SwiftUI

struct CompetitionDeductionForm: View {
    @Binding var deduction: CompetitionViewModel.DeductionFormData
    let availableAthletes: [Athlete]
    let availableStuntGroups: [StuntGroup]
    let availableSkills: [Skill]
    let onDelete: () -> Void

    // Filter statuses to relevant ones (excluding "Hit" or "Not Attempted" maybe?)
    // Or just use all cases that make sense for deductions.
    // LiveRoutine uses: PerformanceStatus.allCases.filter { ... }

    private var availableTypes: [PerformanceStatus] {
        PerformanceStatus.allCases.filter { status in
            status != .hit && status != .notAttempted && status != .missedSkill
        }
    }

    // Determine skill type implication from the selected status to show correct picker?
    // Start with showing both or strictly based on status type.
    // PerformanceStatus.applicableSkillTypes returns a Set.

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header
            HStack {
                Text(deduction.performanceStatus.rawValue)
                    .font(.headline)
                    .foregroundColor(deduction.performanceStatus.color)

                Spacer()

                // Collapse button (chevron) could be handled by parent,
                // but here we just have delete or maybe a "Done" button?
                // InlineMistakeDetailForm has specific checkmark button to collapse.

                Button(action: { deduction.isExpanded.toggle() }) {
                    Image(systemName: "chevron.up")
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 8)

                Button(action: onDelete) {
                    Image(systemName: "trash")
                        .foregroundColor(.red)
                }
                .buttonStyle(.plain)
            }

            if deduction.isExpanded {
                expandedContent
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(deduction.performanceStatus.color.opacity(0.5), lineWidth: 1)
        )
    }

    @ViewBuilder
    private var expandedContent: some View {
        VStack(alignment: .leading, spacing: 16) {

            // Type Selector
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(availableTypes) { type in
                        Button(action: {
                            deduction.performanceStatus = type
                            deduction.amount = type.recommendedDeduction  // Auto-update amount
                        }) {
                            Text(type.rawValue)
                                .font(.caption)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(
                                    deduction.performanceStatus == type
                                        ? type.color : Color.gray.opacity(0.2)
                                )
                                .foregroundColor(
                                    deduction.performanceStatus == type ? .white : .primary
                                )
                                .cornerRadius(16)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            // Amount Override
            HStack {
                Text("Deduction Amount:")
                    .font(.subheadline)
                Spacer()
                TextField("Amount", value: $deduction.amount, format: .number)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                    .frame(width: 80)
                    .textFieldStyle(.roundedBorder)
            }

            // Asset Selection (Athlete or Group)
            Group {
                if deduction.performanceStatus.applicableSkillTypes.contains(.stunting) {
                    // Show Stunt Group Picker
                    stuntGroupSelector
                }

                // Show Skill Picker for all relevant types
                skillSelector

                // Show Athlete Picker if applicable (tumbling, etc.)
                // Note: Some statuses apply to both (Illegalities).
                // Maybe show tabs or just both with "Optional"?
                // Let's allow Athlete selection for most things except pure building falls?
                // Actually, "Athlete Fall" implies athlete. "Building Fall" implies group.

                if deduction.performanceStatus.applicableSkillTypes.contains(.tumbling)
                    || deduction.performanceStatus.applicableSkillTypes.contains(.jumping)
                    || deduction.performanceStatus.applicableSkillTypes.contains(.dancing)
                    // Allow for "Other" or generic rules
                    || deduction.performanceStatus.applicableSkillTypes.contains(.other)
                {
                    athleteSelector
                }
            }

            // Notes
            TextField("Notes / Impact (Optional)", text: $deduction.notes, axis: .vertical)
                .lineLimit(2...4)
                .textFieldStyle(.roundedBorder)
        }
    }

    private var stuntGroupSelector: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Stunt Group (Optional)")
                .font(.caption)
                .foregroundColor(.secondary)

            Picker("Stunt Group", selection: $deduction.stuntGroup) {
                Text("None").tag(nil as StuntGroup?)
                ForEach(availableStuntGroups) { group in
                    Text(group.name ?? "Unnamed Group").tag(group as StuntGroup?)
                }
            }
            .pickerStyle(.menu)
            .tint(.primary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(8)
            .background(Color(.systemBackground))
            .cornerRadius(8)
        }
    }

    private var athleteSelector: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Athlete (Optional)")
                .font(.caption)
                .foregroundColor(.secondary)

            Picker("Athlete", selection: $deduction.athlete) {
                Text("None").tag(nil as Athlete?)
                ForEach(availableAthletes) { athlete in
                    Text(athlete.name ?? "Unnamed Athlete").tag(athlete as Athlete?)
                }
            }
            .pickerStyle(.menu)
            .tint(.primary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(8)
            .background(Color(.systemBackground))
            .cornerRadius(8)
        }
    }

    private var skillSelector: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Skill (Optional)")
                .font(.caption)
                .foregroundColor(.secondary)

            Picker("Skill", selection: $deduction.skill) {
                Text("None").tag(nil as Skill?)
                ForEach(availableSkills) { skill in
                    Text(skill.name ?? "Unnamed Skill").tag(skill as Skill?)
                }
            }
            .pickerStyle(.menu)
            .tint(.primary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(8)
            .background(Color(.systemBackground))
            .cornerRadius(8)
        }
    }
}
