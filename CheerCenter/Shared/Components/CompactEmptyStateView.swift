import SwiftUI

/// A lightweight empty state view for use within lists, cards, or sections.
/// Designed for inline contexts where the full-page `EmptyStateView` is too heavy.
struct CompactEmptyStateView: View {
    let message: String
    var systemImage: String?
    var style: Style = .plain
    var iconColor: Color? = nil

    enum Style {
        case plain
        case card
    }

    var body: some View {
        HStack(spacing: AppConfiguration.UI.smallPadding) {
            if let systemImage {
                Image(systemName: systemImage)
                    .foregroundStyle(iconColor ?? .secondary)
            }
            Text(message)
                .foregroundStyle(.secondary)
        }
        .font(.subheadline)
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity, alignment: .center)
        .padding(style == .card ? AppConfiguration.UI.mediumPadding : AppConfiguration.UI.smallPadding)
        .background(
            style == .card ? Color(UIColor.secondarySystemBackground) : Color.clear
        )
        .cornerRadius(style == .card ? AppConfiguration.UI.smallCornerRadius : 0)
    }
}

#Preview("Plain Style") {
    CompactEmptyStateView(
        message: "No items found",
        style: .plain
    )
    .padding()
}

#Preview("Card Style") {
    CompactEmptyStateView(
        message: "No data available",
        systemImage: "tray",
        style: .card
    )
    .padding()
}

#Preview("Inside List") {
    List {
        SwiftUI.Section("Items") {
            CompactEmptyStateView(message: "No items yet")
        }
    }
}
