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
                mode: .selection($skillGroup.skillName),
                teamLevel: teamLevel,
                selectionMode: .single,
                initialFilters: filterOptions,
                lockedFilters: lockedFilters,
                groupingStrategy: .tier
            )
        }
    }

    private var filterOptions: SkillFilterOptions {
        var options = SkillFilterOptions()
        switch categoryType {
        case .stunts: options.category = .stunt
        case .pyramid: options.category = .pyramid
        case .tosses: options.category = .toss
        case .standingTumbling: options.category = .standingTumbling
        case .runningTumbling: options.category = .runningTumbling
        case .jumps: options.category = .jump
        }
        return options
    }

    private var lockedFilters: Set<SkillFilterOptions.FilterType> {
        [.category]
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
            .cornerRadius(AppConfiguration.UI.smallCornerRadius)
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
