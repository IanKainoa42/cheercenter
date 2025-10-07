import SwiftUI
import CoreData

struct AthleteMultiSelectionRow: View {
    let athlete: Athlete
    let isSelected: Bool
    let onToggle: () -> Void

    var body: some View {
        HStack {
            Button(action: onToggle) {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundColor(isSelected ? .green : .gray)
            }

            Text(AthleteNameFormatter.shortName(for: athlete))
                .font(.body)
                .fontWeight(isSelected ? .medium : .regular)

            Spacer()
        }
        .contentShape(Rectangle())
        .performantGesture(policy: .highPriority) {
            // Lightweight gesture handler - just toggle selection
            onToggle()
        }
    }
}
