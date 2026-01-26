import SwiftUI

struct StuntGroupMemberGrid: View {
    let stuntGroup: StuntGroup

    // We use a fixed layout for consistency
    private let columns = [
        GridItem(.flexible()),
        GridItem(.flexible()),
    ]

    var body: some View {
        LazyVGrid(columns: columns, spacing: 8) {
            ForEach(StuntPosition.all, id: \.key) { position in
                // Resolve athlete once here to avoid repeated Core Data validation calls inside the child view
                let rawAthlete = stuntGroup.athlete(for: position.key)
                // Optimized validation: Skip expensive uriRepresentation() check in hot loop.
                // We trust the prefetching and standard Core Data state (not nil, not deleted).
                let athlete = (rawAthlete != nil && !rawAthlete!.isDeleted) ? rawAthlete : nil

                PositionSlotView(
                    positionKey: position.key,
                    positionName: position.title,
                    iconName: position.icon,
                    color: position.color,
                    athlete: athlete
                )
            }
        }
    }
}
