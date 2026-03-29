import SwiftUI

struct StuntGroupCardView: View {
    let stuntGroup: StuntGroup

    private struct PositionSlot {
        let label: String
        let athlete: Athlete?
    }

    private var positions: [PositionSlot] {
        [
            PositionSlot(label: "Flyer", athlete: stuntGroup.flyer),
            PositionSlot(label: "Main", athlete: stuntGroup.mainBase),
            PositionSlot(label: "Side", athlete: stuntGroup.sideBase),
            PositionSlot(label: "Front", athlete: stuntGroup.frontSpot),
            PositionSlot(label: "Spot", athlete: stuntGroup.spotter)
        ]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(stuntGroup.name ?? "Unnamed Group")
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(RedesignColors.textPrimary)

            VStack(spacing: 6) {
                ForEach(positions, id: \.label) { slot in
                    HStack {
                        Text(slot.label)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(RedesignColors.textSecondary)
                            .frame(width: 44, alignment: .leading)

                        Text(slot.athlete?.displayName ?? "—")
                            .font(.system(size: 12))
                            .foregroundColor(
                                slot.athlete != nil
                                    ? RedesignColors.textPrimary
                                    : RedesignColors.textTertiary
                            )

                        Spacer()
                    }
                }
            }
        }
        .padding(14)
        .background(RedesignColors.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }
}
