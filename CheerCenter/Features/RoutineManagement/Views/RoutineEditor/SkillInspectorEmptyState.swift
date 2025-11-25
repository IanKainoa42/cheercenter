import SwiftUI

/// Empty state view displayed when no skill is selected in the inspector panel
struct SkillInspectorEmptyState: View {
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "sidebar.right")
                .font(.system(size: 48))
                .foregroundColor(.secondary.opacity(0.7))

            Text("Inspector")
                .font(.headline)
                .foregroundColor(.secondary)

            Text("Select a skill to edit or assign")
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

#Preview {
    SkillInspectorEmptyState()
}
