import SwiftUI

/// Standardized component for displaying stunt group completion status
struct StuntGroupStatusBadge: View {
    let filledCount: Int

    var isComplete: Bool {
        filledCount == StuntPosition.all.count
    }

    var body: some View {
        Text(isComplete ? "Complete (\(filledCount)/\(StuntPosition.all.count))" : "In Progress (\(filledCount)/\(StuntPosition.all.count))")
            .font(.caption.weight(.medium))
            .foregroundColor(isComplete ? AppConfiguration.Colors.success : AppConfiguration.Colors.warning)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(isComplete ? AppConfiguration.Colors.success.opacity(0.1) : AppConfiguration.Colors.warning.opacity(0.1))
            .clipShape(Capsule())
    }
}
