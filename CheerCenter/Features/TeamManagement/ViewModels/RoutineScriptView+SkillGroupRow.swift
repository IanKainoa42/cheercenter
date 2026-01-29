import SwiftUI

/// Row for selecting a skill with group count
/// Skills are selected from dropdown picker (no text input)
/// Picker is filtered by team level and category type
struct SkillGroupRow: View {
    @Binding var skillGroup: SkillGroupEntry
    let accentColor: Color
    let categoryType: RoutineDifficultyCategoryType
    let teamLevel: Int
    @State private var showingSkillPicker = false

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 12) {
                skillPickerButton
                groupCountStepper
            }

            if skillGroup.unassignedCount > 0 {
                HStack(spacing: 4) {
                    Image(systemName: "exclamationmark.triangle.fill")
                    Text(
                        "\(skillGroup.unassignedCount) unassigned - assign athletes or remove skill"
                    )
                }
                .font(.caption)
                .foregroundColor(.orange)
                .padding(.leading, 4)
            }
        }
        .sheet(isPresented: $showingSkillPicker) {
            UnifiedSkillPickerView(
                teamLevel: teamLevel,
                selectionMode: .single,
                onSkillSelected: { skill in
                    skillGroup.skillName = skill.name
                },
                groupingStrategy: .tier,
                lockedCategory: mapCategory(categoryType)
            )
        }
    }

    private func mapCategory(_ type: RoutineDifficultyCategoryType) -> SkillFilterOptions.CategoryFilter {
        switch type {
        case .stunts: return .stunt
        case .pyramid: return .pyramid
        case .tosses: return .toss
        case .standingTumbling: return .standingTumbling
        case .runningTumbling: return .runningTumbling
        case .jumps: return .jump
        }
    }

    // MARK: - Private Subviews

    private var skillPickerButton: some View {
        Button(action: {
            showingSkillPicker = true
        }) {
            HStack {
                Text(skillGroup.skillName.isEmpty ? "Select skill" : skillGroup.skillName)
                    .font(.subheadline)
                    .foregroundColor(skillGroup.skillName.isEmpty ? .secondary : .primary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.down")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Color.gray.opacity(0.1))
            .cornerRadius(8)
        }
        .buttonStyle(.plain)
    }

    private var groupCountStepper: some View {
        HStack {
            Text("\(categoryType.unitsLabel):")
                .font(.caption)
                .foregroundColor(.secondary)

            Stepper(value: $skillGroup.participantCount, in: 0...40) {
                Text("\(skillGroup.participantCount)")
                    .font(.headline.monospacedDigit())
                    .foregroundColor(accentColor)
                    .frame(minWidth: 30)
            }
        }
    }
}
