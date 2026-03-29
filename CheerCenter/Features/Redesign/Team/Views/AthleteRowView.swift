import SwiftUI

struct AthleteRowView: View {
    let athlete: Athlete

    private var initial: String {
        String(athlete.displayName.prefix(1)).uppercased()
    }

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(RedesignColors.stunts.opacity(0.25))
                    .frame(width: 36, height: 36)
                Text(initial)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(RedesignColors.stunts)
            }

            Text(athlete.displayName)
                .font(.system(size: 15, weight: .medium))
                .foregroundColor(RedesignColors.textPrimary)

            Spacer()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(RedesignColors.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }
}
