import SwiftUI

/// Empty state view displayed when no skill is selected in the inspector panel
struct SkillInspectorEmptyState: View {
    var body: some View {
        EmptyStateView(
            systemImage: "sidebar.right",
            title: "Inspector",
            message: "Select a skill to edit or assign"
        ) {
            EmptyView()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

#Preview {
    SkillInspectorEmptyState()
}
