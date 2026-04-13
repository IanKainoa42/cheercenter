import SwiftUI

/// Standardized component for displaying stunt group completion status
struct StuntGroupStatusBadge: View {
    let stuntGroup: StuntGroup

    var body: some View {
        let filledCount = stuntGroup.filledPositionsCount
        let isFull = filledCount == StuntPosition.all.count
        let isReady = stuntGroup.hasRequiredPositions

        Text(statusText(filledCount: filledCount, isFull: isFull, isReady: isReady))
            .font(.caption.weight(.medium))
            .foregroundColor(isFull ? AppConfiguration.Colors.success : (isReady ? AppConfiguration.Colors.primary : AppConfiguration.Colors.warning))
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(isFull ? AppConfiguration.Colors.success.opacity(0.1) : (isReady ? AppConfiguration.Colors.primary.opacity(0.1) : AppConfiguration.Colors.warning.opacity(0.1)))
            .clipShape(Capsule())
    }

    private func statusText(filledCount: Int, isFull: Bool, isReady: Bool) -> String {
        if isFull {
            return "Complete (\(filledCount)/\(StuntPosition.all.count))"
        } else if isReady {
            return "Ready (\(filledCount)/\(StuntPosition.all.count))"
        } else {
            return "Incomplete (\(filledCount)/\(StuntPosition.all.count))"
        }
    }
}
