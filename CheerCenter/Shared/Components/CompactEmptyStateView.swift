import SwiftUI

/// A lightweight empty state view for use within lists, cards, or sections.
/// Designed for inline contexts where the full-page `EmptyStateView` is too heavy.
struct CompactEmptyStateView<Content: View>: View {
    let message: String
    var systemImage: String?
    var style: Style = .plain
    var iconColor: Color? = nil
    let content: Content

    enum Style {
        case plain
        case card
    }

    init(
        message: String,
        systemImage: String? = nil,
        style: Style = .plain,
        iconColor: Color? = nil,
        @ViewBuilder content: () -> Content = { EmptyView() }
    ) {
        self.message = message
        self.systemImage = systemImage
        self.style = style
        self.iconColor = iconColor
        self.content = content()
    }

    var body: some View {
        VStack(spacing: AppConfiguration.UI.smallPadding) {
            HStack(spacing: AppConfiguration.UI.smallPadding) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .foregroundStyle(iconColor ?? .secondary)
                        .accessibilityHidden(true)
                }
                Text(message)
                    .foregroundStyle(.secondary)
            }
            .font(.subheadline)
            .multilineTextAlignment(.center)
            .accessibilityElement(children: .combine)
            .accessibilityLabel(message)

            content
        }
        .frame(maxWidth: .infinity, alignment: .center)
        .padding(style == .card ? AppConfiguration.UI.mediumPadding : AppConfiguration.UI.smallPadding)
        .background(
            style == .card ? Color(UIColor.secondarySystemBackground) : Color.clear
        )
        .cornerRadius(style == .card ? AppConfiguration.UI.smallCornerRadius : 0)
    }
}

// Add an extension for easier initialization when there's no custom content
extension CompactEmptyStateView where Content == EmptyView {
    init(
        message: String,
        systemImage: String? = nil,
        style: Style = .plain,
        iconColor: Color? = nil
    ) {
        self.init(
            message: message,
            systemImage: systemImage,
            style: style,
            iconColor: iconColor
        ) {
            EmptyView()
        }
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

#Preview("With Content") {
    CompactEmptyStateView(
        message: "No upcoming competitions",
        systemImage: "trophy.circle",
        style: .card
    ) {
        Button("Schedule Competition") {}
            .buttonStyle(.borderedProminent)
    }
    .padding()
}

#Preview("Inside List") {
    List {
        SwiftUI.Section("Items") {
            CompactEmptyStateView(message: "No items yet")
        }
    }
}
