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
        VStack(spacing: 0) {
            rowHeader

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
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .animation(.easeInOut(duration: 0.2), value: deduction.isExpanded)
        .background(Color(.systemGray6)) // Match container background
        .cornerRadius(AppConfiguration.UI.cardCornerRadius)
        .overlay(
            RoundedRectangle(cornerRadius: AppConfiguration.UI.cardCornerRadius)
                .stroke(deduction.performanceStatus.color.opacity(0.5), lineWidth: 1)
        )
    }

    private var rowHeader: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                // Status Name and Chevron
                HStack(spacing: 6) {
                    Text(deduction.performanceStatus.rawValue)
                        .font(.headline)
                        .foregroundColor(deduction.performanceStatus.color)

                    Image(systemName: "chevron.right")
                        .rotationEffect(.degrees(deduction.isExpanded ? 90 : 0))
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                // Skill Description (if any)
                if let skill = deduction.skill {
                    Text(skill.name ?? "Unknown Skill")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                // Entity Description (Athlete or Group)
                if let athlete = deduction.athlete {
                    Text(AthleteNameFormatter.shortName(for: athlete))
                        .font(.caption2)
                        .foregroundColor(.secondary)
                } else if let group = deduction.stuntGroup {
                    Text(group.name ?? "Group")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                // Amount
                Text(String(format: "-%.2f", deduction.amount))
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(AppConfiguration.Colors.error)

                // Delete Button
                Button(action: onDelete) {
                    Image(systemName: "trash.circle.fill")
                        .foregroundColor(AppConfiguration.Colors.error.opacity(0.8))
                        .font(.title3)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Remove deduction")
            }
        }
        .padding(12)
        .contentShape(Rectangle()) // Make the whole area tappable
        .onTapGesture {
            withAnimation {
                deduction.isExpanded.toggle()
            }
        }
        // Visual feedback for expansion state
        .background(
            deduction.isExpanded
                ? AppConfiguration.Colors.tertiaryBackground
                : Color.clear
        )
    }
}
