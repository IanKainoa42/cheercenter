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
            RoutineScriptSkillPickerView(
                teamLevel: teamLevel,
                categoryType: categoryType,
                requiredTier: slot.requiredTier,
                selectedSkillName: $slot.skillName
            )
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
