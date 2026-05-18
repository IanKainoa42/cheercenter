import SwiftUI

struct HitRateRingView: View {
    let hitRate: Double // 0.0 – 1.0

    private let lineWidth: CGFloat = 12

    var body: some View {
        ZStack {
            // Background ring
            Circle()
                .stroke(RedesignColors.cardBackground, lineWidth: lineWidth)
                .accessibilityHidden(true)

            // Foreground ring trimmed to hit rate
            Circle()
                .trim(from: 0, to: CGFloat(hitRate))
                .stroke(
                    RedesignColors.stunts,
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(.easeOut(duration: 0.6), value: hitRate)
                .accessibilityHidden(true)

            // Center text
            VStack(spacing: 2) {
                Text("\(Int(hitRate * 100))%")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundColor(RedesignColors.textPrimary)

                Text("Hit Rate")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(RedesignColors.textSecondary)
            }
        }
        .frame(width: 120, height: 120)
        .accessibilityElement(children: .combine)
        .accessibilityValue("\(Int(hitRate * 100))%")
    }
}
