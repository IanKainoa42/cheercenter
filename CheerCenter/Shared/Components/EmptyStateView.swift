import SwiftUI

struct EmptyStateView<Content: View>: View {
    let brandIcon: BrandIcon
    let title: String
    let message: String
    let showsBrandHeader: Bool
    let content: Content

    init(
        brandIcon: BrandIcon,
        title: String,
        message: String,
        showsBrandHeader: Bool = true,
        @ViewBuilder content: () -> Content
    ) {
        self.brandIcon = brandIcon
        self.title = title
        self.message = message
        self.showsBrandHeader = showsBrandHeader
        self.content = content()
    }

    init(
        systemImage: String,
        title: String,
        message: String,
        iconColor: Color? = nil,
        showsBrandHeader: Bool = true,
        @ViewBuilder content: () -> Content
    ) {
        self.init(
            brandIcon: .legacy(systemName: systemImage),
            title: title,
            message: message,
            showsBrandHeader: showsBrandHeader,
            content: content
        )
    }

    var body: some View {
        VStack(spacing: AppConfiguration.UI.largePadding) {
            if showsBrandHeader {
                BrandLockupView(style: .compact, markHeight: 40, wordmarkSize: 20, showsTagline: true)
                    .padding(.bottom, AppConfiguration.UI.smallPadding)
            }

            VStack(spacing: AppConfiguration.UI.largePadding) {
                BrandIconView(icon: brandIcon, size: 56)
                    .accessibilityHidden(true)

                VStack(spacing: AppConfiguration.UI.smallPadding) {
                    Text(title)
                        .font(.title2)
                        .fontWeight(.semibold)
                        .multilineTextAlignment(.center)

                    SecondaryLabel(text: message, font: .body)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, AppConfiguration.UI.largePadding * 1.33)
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel("\(title), \(message)")

            content
        }
        .padding(.vertical, AppConfiguration.UI.largePadding * 2)
        .padding(.horizontal, AppConfiguration.UI.cardPadding)
        .frame(maxWidth: .infinity)
    }
}

extension EmptyStateView where Content == AnyView {
    init(
        brandIcon: BrandIcon,
        title: String,
        message: String,
        showsBrandHeader: Bool = true,
        actionTitle: String? = nil,
        action: (() -> Void)? = nil
    ) {
        self.init(
            brandIcon: brandIcon,
            title: title,
            message: message,
            showsBrandHeader: showsBrandHeader,
            content: { AnyView(EmptyStateActionContent(actionTitle: actionTitle, action: action)) }
        )
    }

    init(
        systemImage: String,
        title: String,
        message: String,
        iconColor: Color? = nil,
        showsBrandHeader: Bool = true,
        actionTitle: String? = nil,
        action: (() -> Void)? = nil
    ) {
        self.init(
            brandIcon: .legacy(systemName: systemImage),
            title: title,
            message: message,
            showsBrandHeader: showsBrandHeader,
            content: { AnyView(EmptyStateActionContent(actionTitle: actionTitle, action: action)) }
        )
    }
}

private struct EmptyStateActionContent: View {
    let actionTitle: String?
    let action: (() -> Void)?

    var body: some View {
        Group {
            if let actionTitle, let action {
                Button(action: action) {
                    HStack(spacing: 8) {
                        BrandIconView(icon: .plus, size: 18, tint: BrandIconColor.onBrandFill)
                        Text(actionTitle)
                            .font(.headline)
                            .foregroundStyle(BrandIconColor.onBrandFill)
                    }
                    .padding(.horizontal, AppConfiguration.UI.largePadding)
                    .padding(.vertical, AppConfiguration.UI.mediumPadding)
                    .background(AppConfiguration.Colors.primary)
                    .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            } else {
                EmptyView()
            }
        }
    }
}

/// A wrapper for EmptyStateView that applies modifiers for use within a List.
/// This ensures the empty state appears correctly without list separators or backgrounds.
struct ListEmptyStateView<Content: View>: View {
    let systemImage: String
    let title: String
    let message: String
    let iconColor: Color?
    let showsBrandHeader: Bool
    let content: Content

    init(
        systemImage: String,
        title: String,
        message: String,
        iconColor: Color? = nil,
        showsBrandHeader: Bool = true,
        @ViewBuilder content: () -> Content
    ) {
        self.systemImage = systemImage
        self.title = title
        self.message = message
        self.iconColor = iconColor
        self.showsBrandHeader = showsBrandHeader
        self.content = content()
    }

    var body: some View {
        EmptyStateView(
            systemImage: systemImage,
            title: title,
            message: message,
            iconColor: iconColor,
            showsBrandHeader: showsBrandHeader
        ) {
            content
        }
        .listRowSeparator(.hidden)
        .listRowBackground(Color.clear)
        // Add some top padding to push it down from the navigation bar/header
        .padding(.top, AppConfiguration.UI.largePadding)
    }
}

extension ListEmptyStateView where Content == AnyView {
    init(
        systemImage: String,
        title: String,
        message: String,
        iconColor: Color? = nil,
        showsBrandHeader: Bool = true,
        actionTitle: String? = nil,
        action: (() -> Void)? = nil
    ) {
        self.init(
            systemImage: systemImage,
            title: title,
            message: message,
            iconColor: iconColor,
            showsBrandHeader: showsBrandHeader
        ) {
            AnyView(EmptyStateActionContent(actionTitle: actionTitle, action: action))
        }
    }
}

#Preview {
    EmptyStateView(
        systemImage: "person.3.fill",
        title: "No teams yet",
        message: "Create your first team to start organizing athletes and routines",
        actionTitle: "Create First Team",
        action: {}
    )
}

#Preview("Custom Content") {
    EmptyStateView(
        systemImage: "star.circle",
        title: "No skills yet",
        message: "Add skills to build your routine"
    ) {
        VStack(spacing: 12) {
            Button("Action 1") {}
                .buttonStyle(.borderedProminent)
            Button("Action 2") {}
                .buttonStyle(.bordered)
        }
    }
}

#Preview("Inside List") {
    List {
        ListEmptyStateView(
            systemImage: "person.3.fill",
            title: "No teams yet",
            message: "Create your first team to start organizing athletes and routines",
            actionTitle: "Create First Team",
            action: {}
        )
    }
    .listStyle(.plain)
}
