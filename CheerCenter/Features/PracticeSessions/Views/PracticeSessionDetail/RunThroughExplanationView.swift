import SwiftUI

struct RunThroughExplanationView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Practice Session Recording")
                .font(.headline)
            Text("This session assumes all skills were hit successfully. Only record deductions for skills that had issues. If no deduction is recorded, the skill is considered a hit.")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.blue.opacity(0.1))
        )
    }
}
