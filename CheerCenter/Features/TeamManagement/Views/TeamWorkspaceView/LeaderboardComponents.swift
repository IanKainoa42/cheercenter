import SwiftUI

struct LeaderboardCard: View {
    let title: String
    let icon: String
    let athletes: [AthleteStat]
    let emptyMessage: String
    let color: Color
    var onBroadcast: (() -> Void)? = nil

    var body: some View {
        DashboardCard(
            title: title, icon: icon,
            action: {
                if let onBroadcast {
                    Button(action: onBroadcast) {
                        Label("Broadcast", systemImage: "tv.badge.wifi")
                            .labelStyle(.iconOnly)
                    }
                } else {
                    EmptyView()
                }
            }
        ) {
            if athletes.isEmpty {
                Text(emptyMessage)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding()
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(athletes.enumerated()), id: \.element.id) { index, athlete in
                        AthleteRankRow(
                            rank: index + 1,
                            name: athlete.name,
                            value: athlete.value,
                            subValue: athlete.subValue,
                            color: color
                        )
                        if index < athletes.count - 1 {
                            Divider()
                                .padding(.leading, 36)
                        }
                    }
                }
            }
        }
    }
}

struct AthleteRankRow: View {
    let rank: Int
    let name: String
    let value: String
    let subValue: String?
    let color: Color

    var body: some View {
        HStack(spacing: 12) {
            // Rank Badge
            ZStack {
                if rank <= 3 {
                    Circle()
                        .fill(rankColor(for: rank))
                        .frame(width: 24, height: 24)
                    Text("\(rank)")
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                } else {
                    Text("\(rank)")
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundColor(.secondary)
                        .frame(width: 24)
                }
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(name)
                    .font(.subheadline)
                    .fontWeight(.medium)

                if let subValue = subValue {
                    Text(subValue)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }

            Spacer()

            Text(value)
                .font(.callout)
                .fontWeight(.bold)
                .foregroundColor(color)
        }
        .padding(.vertical, 8)
    }

    private func rankColor(for rank: Int) -> Color {
        switch rank {
        case 1: return .yellow
        case 2: return .gray
        case 3: return .orange  // Bronze-ish
        default: return .secondary
        }
    }
}
