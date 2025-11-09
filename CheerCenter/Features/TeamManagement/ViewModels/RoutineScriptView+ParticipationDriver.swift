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
            requirementPicker
            skillPickerButton
        }
    }

    // MARK: - Private Subviews

    private var driverLabel: some View {
        Text(driver.label)
            .font(.caption.weight(.semibold))
            .foregroundStyle(accentColor)
    }

    private var requirementPicker: some View {
        Picker(
            "Participation Requirement",
            selection: Binding(
                get: { driver.selectedRequirement },
                set: { newValue in
                    var updatedDriver = driver
                    updatedDriver.selectedRequirement = newValue
                    driver = updatedDriver
                }
            )
        ) {
            ForEach(driver.requirementOptions) { option in
                Text(option.displayName).tag(option)
            }
        }
        .pickerStyle(.segmented)
    }

    private var skillPickerButton: some View {
        Button(action: {
            showingSkillPicker = true
        }) {
            HStack {
                Text(driver.skillName.isEmpty
                     ? "Select skill for \(driver.selectedRequirement.displayName)"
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
            RoutineScriptSkillPickerView(
                teamLevel: teamLevel,
                categoryType: categoryType,
                requiredTier: nil, // Participation drivers don't have tier restrictions
                selectedSkillName: Binding(
                    get: { driver.skillName },
                    set: { newValue in
                        var updatedDriver = driver
                        updatedDriver.skillName = newValue
                        driver = updatedDriver
                    }
                )
            )
        }
    }
}