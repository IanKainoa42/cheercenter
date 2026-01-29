import SwiftUI

struct DifficultySkillSlotRow: View {
    @Binding var slot: RoutineDifficultySkillSlot
    let accentColor: Color
    let categoryType: RoutineDifficultyCategoryType
    let teamLevel: Int
    @State private var showingSkillPicker = false

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            slotHeader
            skillPickerButton
        }
        .sheet(isPresented: $showingSkillPicker) {
            UnifiedSkillPickerView(
                teamLevel: teamLevel,
                selectionMode: .single,
                onSkillSelected: { skill in
                    slot.skillName = skill.name
                },
                groupingStrategy: .tier,
                lockedCategory: mapCategory(categoryType),
                lockedDifficulty: mapTier(slot.requiredTier)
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

    private func mapTier(_ tier: SkillExpectation) -> SkillFilterOptions.DifficultyFilter {
        switch tier {
        case .levelAppropriate: return .levelAppropriate
        case .advanced: return .advanced
        case .elite: return .elite
        }
    }

    // MARK: - Private Subviews

    private var slotHeader: some View {
        HStack {
            Text(slot.label)
                .font(.caption.weight(.semibold))
                .foregroundStyle(accentColor)
            Spacer()
            Text(slot.requiredTier.label)
                .font(.caption2.weight(.medium))
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(
                    Capsule()
                        .fill(accentColor.opacity(0.15))
                )
            if let requirement = slot.requiredParticipation {
                Text(requirement.displayName)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var skillPickerButton: some View {
        Button(action: {
            showingSkillPicker = true
        }) {
            HStack {
                Text(slot.skillName.isEmpty
                     ? "Select skill"
                     : slot.skillName)
                    .font(.subheadline)
                    .foregroundColor(slot.skillName.isEmpty ? .secondary : .primary)
                Spacer()
                Image(systemName: "chevron.right")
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
}
