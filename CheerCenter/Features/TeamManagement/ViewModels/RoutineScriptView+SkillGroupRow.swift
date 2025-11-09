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
        HStack(spacing: 12) {
            skillPickerButton
            groupCountStepper
        }
        .sheet(isPresented: $showingSkillPicker) {
            RoutineScriptSkillPickerView(
                teamLevel: teamLevel,
                categoryType: categoryType,
                requiredTier: nil, // No tier restriction for skill groups
                selectedSkillName: $skillGroup.skillName
            )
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
            
            Stepper(value: $skillGroup.groupCount, in: 0...20) {
                Text("\(skillGroup.groupCount)")
                    .font(.headline.monospacedDigit())
                    .foregroundColor(accentColor)
                    .frame(minWidth: 30)
            }
        }
    }
}