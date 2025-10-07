import SwiftUI
import Foundation

// MARK: - Quick Action Card Content

struct QuickActionCardContent: View {
    let title: String
    let icon: String
    let color: Color
    let isEnabled: Bool

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(isEnabled ? color : .gray)
            Text(title)
                .font(.caption.weight(.medium))
                .foregroundColor(isEnabled ? .primary : .secondary)
                .multilineTextAlignment(.center)
        }
        .frame(height: 80)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.gray.opacity(0.1))
        )
        .opacity(isEnabled ? 1.0 : 0.6)
    }
}

// MARK: - Team Stat Card

struct TeamStatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundColor(color)
            Text(value)
                .font(.headline.weight(.semibold))
                .foregroundColor(.primary)
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color.gray.opacity(0.1))
        )
    }
}

// MARK: - Switch Team Button

struct SwitchTeamButton: View {
    let action: () -> Void
    
    var body: some View {
        Button {
            action()
        } label: {
            Label("Switch Team", systemImage: "arrow.uturn.backward")
        }
    }
}

// MARK: - Loading Overlay View

struct LoadingOverlayView: View {
    let message: String

    var body: some View {
        ZStack {
            Color.black.opacity(0.2)
                .ignoresSafeArea()

            VStack(spacing: 12) {
                ProgressView()
                    .scaleEffect(1.2)
                Text(message)
                    .font(.headline)
                    .foregroundColor(.primary)
            }
            .padding(24)
            .background(.ultraThinMaterial)
            .cornerRadius(16)
        }
        .transition(.opacity)
    }
}

// MARK: - Tab Loading Placeholder

struct TabLoadingPlaceholder: View {
    let title: String

    var body: some View {
        VStack(spacing: 12) {
            Spacer()
            ProgressView()
            Text("Preparing \(title)…")
                .font(.subheadline)
                .foregroundColor(.secondary)
            Spacer()
        }
        .frame(maxWidth: .infinity)
        .background(Color(.systemGroupedBackground))
    }
}

// MARK: - Lazy Tab

struct LazyTab<Content: View, Placeholder: View>: View {
    let isLoaded: Bool
    let buildContent: () -> Content
    let buildPlaceholder: () -> Placeholder

    init(
        isLoaded: Bool,
        @ViewBuilder content: @escaping () -> Content,
        @ViewBuilder placeholder: @escaping () -> Placeholder
    ) {
        self.isLoaded = isLoaded
        self.buildContent = content
        self.buildPlaceholder = placeholder
    }

    var body: some View {
        Group {
            if isLoaded {
                buildContent()
            } else {
                buildPlaceholder()
            }
        }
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
            color: .blue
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
        Color.blue.opacity(0.3)
        LoadingOverlayView(message: "Syncing team data…")
    }
}

#Preview("TabLoadingPlaceholder") {
    TabLoadingPlaceholder(title: "Athletes")
}
