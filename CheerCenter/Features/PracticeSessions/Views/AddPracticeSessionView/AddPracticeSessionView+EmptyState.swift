import SwiftUI

struct AddPracticeSessionViewEmptyState: View {
    var body: some View {
        EmptyStateView(
            systemImage: "exclamationmark.triangle",
            title: "No Routine Found",
            message: "This team doesn't have a routine set up yet. Please create a routine before recording practice sessions."
        )
    }
}

#Preview("Empty State") {
    AddPracticeSessionViewEmptyState()
        .padding()
}
