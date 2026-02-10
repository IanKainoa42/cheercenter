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
            .cornerRadius(AppConfiguration.UI.smallCornerRadius)
        }
        .buttonStyle(.plain)
        .sheet(isPresented: $showingSkillPicker) {
            UnifiedSkillPickerView(
                mode: .selection($driver.skillName),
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
}
