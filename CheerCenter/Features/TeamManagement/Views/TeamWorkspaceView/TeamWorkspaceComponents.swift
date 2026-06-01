import SwiftUI

// MARK: - Quick Action Card Content

struct QuickActionCardContent: View {
    let title: String
    let icon: String
    let color: Color
    let isEnabled: Bool

    var body: some View {
        VStack(spacing: AppConfiguration.UI.smallPadding) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(isEnabled ? color : .gray)
                .accessibilityHidden(true)

            if isEnabled {
                Text(title)
                    .font(.caption.weight(.medium))
                    .foregroundColor(.primary)
                    .multilineTextAlignment(.center)
            } else {
                SecondaryLabel(text: title, font: .caption.weight(.medium))
                    .multilineTextAlignment(.center)
            }
        }
        .frame(height: 80)
        .frame(maxWidth: .infinity)
        .background(
            .ultraThinMaterial,
            in: RoundedRectangle(
                cornerRadius: AppConfiguration.UI.mediumCornerRadius,
                style: .continuous
            )
        )
        .opacity(isEnabled ? 1.0 : 0.6)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(isEnabled ? title : "\(title), unavailable")
        .accessibilityAddTraits(isEnabled ? [] : .isStaticText)
    }
}

// MARK: - Team Stat Card

struct TeamStatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(spacing: AppConfiguration.UI.smallPadding / 2) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundColor(color)
            Text(value)
                .font(.headline.weight(.semibold))
                .foregroundColor(.primary)
            SecondaryLabel(text: title)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, AppConfiguration.UI.mediumPadding)
        .background(
            .ultraThinMaterial,
            in: RoundedRectangle(
                cornerRadius: AppConfiguration.UI.mediumCornerRadius,
                style: .continuous
            )
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title): \(value)")
    }
}

// MARK: - Previews

#Preview("QuickActionCardContent") {
    VStack(spacing: 20) {
        QuickActionCardContent(
            title: "Team Details",
            icon: "info.circle",
            color: .indigo,
            isEnabled: true
        )
        QuickActionCardContent(
            title: "Disabled Action",
            icon: "star.circle",
            color: .purple,
            isEnabled: false
        )
    }
    .padding()
}

#Preview("TeamStatCard") {
    HStack(spacing: 20) {
        TeamStatCard(
            title: "Athletes",
            value: "12",
            icon: "person.3.fill",
            color: AppConfiguration.Colors.primary
        )
        TeamStatCard(
            title: "Sessions",
            value: "5",
            icon: "chart.bar.doc.horizontal.fill",
            color: .green
        )
    }
    .padding()
}

