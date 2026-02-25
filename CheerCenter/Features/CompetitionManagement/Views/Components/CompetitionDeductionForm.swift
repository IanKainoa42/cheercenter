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
        VStack(alignment: .leading, spacing: 0) {
            // Header
            rowHeader

            if deduction.isExpanded {
                DeductionEditorView(
                    type: Binding(
                        get: { deduction.performanceStatus },
                        set: { if let v = $0 { deduction.performanceStatus = v } }
                    ),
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
                .padding(.horizontal, 12)
                .padding(.bottom, 12)
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .animation(.easeInOut(duration: 0.2), value: deduction.isExpanded)
        .background(Color(.systemGray6)) // Match container background
        .cornerRadius(AppConfiguration.UI.mediumCornerRadius)
        .overlay(
            RoundedRectangle(cornerRadius: AppConfiguration.UI.mediumCornerRadius)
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
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isButton)
            .accessibilityHint("Double tap to toggle details")
            .accessibilityLabel(rowHeaderAccessibilityLabel)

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
                .frame(width: 44, height: 44)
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

    private var rowHeaderAccessibilityLabel: String {
        var label = deduction.performanceStatus.rawValue
        if let skill = deduction.skill {
            label += ", \(skill.name ?? "Unknown Skill")"
        }
        if let athlete = deduction.athlete {
            label += ", \(AthleteNameFormatter.shortName(for: athlete))"
        } else if let group = deduction.stuntGroup {
            label += ", \(group.name ?? "Group")"
        }
        label += ", \(deduction.isExpanded ? "Expanded" : "Collapsed")"
        return label
    }
}
