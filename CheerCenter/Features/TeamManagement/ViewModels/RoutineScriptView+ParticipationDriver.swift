import SwiftUI

struct DifficultyParticipationDriverView: View {
    @Binding var driver: DifficultyParticipationDriver
    let accentColor: Color
    let categoryType: RoutineDifficultyCategoryType
    let teamLevel: Int
    @State private var showingSkillPicker = false

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            driverLabel
            // Participation requirement picker removed - majority, most, and max tabs are not displayed
            skillPickerButton
        }
    }

    // MARK: - Private Subviews

    private var driverLabel: some View {
        Text(driver.label)
            .font(.caption.weight(.semibold))
            .foregroundStyle(accentColor)
    }

    private var skillPickerButton: some View {
        Button(action: {
            showingSkillPicker = true
        }) {
            HStack {
                Text(driver.skillName.isEmpty
                     ? "Select skill"
                     : driver.skillName)
                    .font(.subheadline)
                    .foregroundColor(driver.skillName.isEmpty ? .secondary : .primary)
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
        .sheet(isPresented: $showingSkillPicker) {
            UnifiedSkillPickerView(
                teamLevel: teamLevel,
                selectionMode: .single,
                onSkillSelected: { skill in
                    driver.skillName = skill.name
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
}
