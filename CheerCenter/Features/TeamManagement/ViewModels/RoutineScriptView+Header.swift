import SwiftUI

struct RoutineScriptHeader: View {
    let totalPlannedSkills: Int

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Routine Script")
                    .font(.title3.weight(.semibold))
                    .accessibilityAddTraits(.isHeader)
                Text("Plan difficulty requirements before building the routine.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Label {
                Text("\(totalPlannedSkills)")
                    .monospacedDigit()
            } icon: {
                Image(systemName: "sum")
            }
            .padding(.vertical, 6)
            .padding(.horizontal, 10)
            .background(
                Capsule()
                    .fill(Color.accentColor.opacity(0.15))
            )
            .accessibilityLabel("Planned skills: \(totalPlannedSkills)")
        }
    }
}
