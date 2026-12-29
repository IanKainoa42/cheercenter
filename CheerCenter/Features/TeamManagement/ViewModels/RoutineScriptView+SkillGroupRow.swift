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
    @State private var showingSkillPicker = false
    @State private var showingCountPrompt = false
    @State private var pendingCount: Int = 1

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 12) {
                skillPickerButton
                groupCountStepper
            }

            if skillGroup.unassignedCount > 0 {
                HStack(spacing: 4) {
                    BrandIconView(icon: .warning, size: 14, tint: AppConfiguration.Colors.warning)
                    Text(
                        "\(skillGroup.unassignedCount) unassigned - assign athletes or remove skill"
                    )
                }
                .font(.caption)
                .foregroundStyle(AppConfiguration.Colors.warning)
                .padding(.leading, 4)
            }
        }
        .sheet(isPresented: $showingSkillPicker, onDismiss: onSkillPickerDismiss) {
            UnifiedSkillPickerView(
                mode: .selection($skillGroup.skillName),
                teamLevel: teamLevel,
                selectionMode: .single,
                initialFilters: filterOptions,
                lockedFilters: lockedFilters,
                groupingStrategy: .tier
            )
        }
        .sheet(isPresented: $showingCountPrompt) {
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

    private func onSkillPickerDismiss() {
        // If a skill was just selected and count is still 0, prompt for count
        guard !skillGroup.skillName.isEmpty, skillGroup.participantCount == 0 else { return }
        pendingCount = 1
        showingCountPrompt = true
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
            showingSkillPicker = true
        }) {
            HStack {
                Text(skillGroup.skillName.isEmpty ? "Select skill" : skillGroup.skillName)
                    .font(.subheadline)
                    .foregroundColor(skillGroup.skillName.isEmpty ? .secondary : .primary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                BrandSystemImage(name: "chevron.down", size: 11)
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
                    .foregroundStyle(BrandIconColor.token)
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
                    .foregroundStyle(BrandIconColor.token)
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
            .tint(AppConfiguration.Colors.primary)
        }
        .padding(24)
    }
}
