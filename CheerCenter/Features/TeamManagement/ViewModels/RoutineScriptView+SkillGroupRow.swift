import SwiftUI

/// Row for selecting a skill with group count
/// Skills are selected from dropdown picker (no text input)
/// Picker is filtered by team level and category type
/// After selecting a skill, prompts for participant count so scoring works
/// even without assigned athletes
struct SkillGroupRow: View {
    @Binding var skillGroup: SkillGroupEntry
    let accentColor: Color
    let categoryType: RoutineDifficultyCategoryType
    let teamLevel: Int
    enum ActiveSheet: Identifiable {
        case skillPicker, countPrompt
        var id: Self { self }
    }
    @State private var activeSheet: ActiveSheet?
    @State private var pendingCount: Int = 1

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
        .sheet(item: $activeSheet) { sheet in
            switch sheet {
            case .skillPicker:
                UnifiedSkillPickerView(
                    mode: .selection($skillGroup.skillName),
                    teamLevel: teamLevel,
                    selectionMode: .single,
                    initialFilters: filterOptions,
                    lockedFilters: lockedFilters,
                    groupingStrategy: .tier
                )
                .onDisappear(perform: onSkillPickerDismiss)
            case .countPrompt:
                ParticipantCountPrompt(
                    skillName: skillGroup.skillName,
                    unitsLabel: categoryType.unitsLabel,
                    count: $pendingCount,
                    accentColor: accentColor
                ) {
                    skillGroup.participantCount = pendingCount
                }
                .presentationDetents([.height(220)])
            }
        }
    }

    private func onSkillPickerDismiss() {
        // If a skill was just selected and count is still 0, prompt for count
        guard !skillGroup.skillName.isEmpty, skillGroup.participantCount == 0 else { return }
        pendingCount = 1
        activeSheet = .countPrompt
    }

    private var filterOptions: SkillFilterOptions {
        var options = SkillFilterOptions()
        switch categoryType {
        case .stunts: options.category = .stunt
        case .pyramid: options.category = .stunt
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
            activeSheet = .skillPicker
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

// MARK: - Participant Count Prompt

/// Compact prompt shown after skill selection to set how many groups/athletes
/// are throwing the skill. Allows building a routine without assigned athletes.
private struct ParticipantCountPrompt: View {
    let skillName: String
    let unitsLabel: String
    @Binding var count: Int
    let accentColor: Color
    let onConfirm: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 16) {
            Text("How many \(unitsLabel.lowercased())?")
                .font(.headline)

            Text(skillName)
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Stepper(value: $count, in: 1...40) {
                Text("\(count)")
                    .font(.system(.title, design: .rounded, weight: .bold))
                    .foregroundColor(accentColor)
                    .frame(maxWidth: .infinity)
            }
            .padding(.horizontal)

            Button {
                onConfirm()
                dismiss()
            } label: {
                Text("Done")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(accentColor)
        }
        .padding(24)
    }
}
