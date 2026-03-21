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

// MARK: - Loading Overlay View

struct LoadingOverlayView: View {
    let message: String

    var body: some View {
        ZStack {
            Color(uiColor: .systemBackground).opacity(0.7)
                .ignoresSafeArea()

            VStack(spacing: 12) {
                PulsingDotsView()
                Text(message)
                    .font(.headline)
                    .foregroundColor(.primary)
            }
            .padding(AppConfiguration.UI.largePadding)
            .background(.ultraThinMaterial)
            .cornerRadius(AppConfiguration.UI.largeCornerRadius)
            .accessibilityElement(children: .combine)
            .accessibilityLabel(message)
        }
        .transition(.opacity)
    }
}

// MARK: - Pulsing Dots View

struct PulsingDotsView: View {
    @State private var scale: CGFloat = 1.0
    private let dotCount = 3
    private let animation = Animation.easeInOut(duration: 0.6).repeatForever(autoreverses: true)

    var body: some View {
        HStack(spacing: 8) {
            ForEach(0..<dotCount, id: \.self) { index in
                Circle()
                    .frame(width: 10, height: 10)
                    .foregroundColor(.secondary)
                    .scaleEffect(scale)
                    .animation(
                        animation.delay(Double(index) * 0.2),
                        value: scale
                    )
            }
        }
        .onAppear {
            scale = 0.5
        }
        .accessibilityHidden(true)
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

#Preview("LoadingOverlayView") {
    ZStack {
        AppConfiguration.Colors.primary.opacity(0.3)
        LoadingOverlayView(message: "Syncing team data…")
    }
}
