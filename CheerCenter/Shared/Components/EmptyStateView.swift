import SwiftUI

struct EmptyStateView<Content: View>: View {
    let systemImage: String
    let title: String
    let message: String
    let iconColor: Color?
    let content: Content

    init(
        systemImage: String,
        title: String,
        message: String,
        iconColor: Color? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.systemImage = systemImage
        self.title = title
        self.message = message
        self.iconColor = iconColor
        self.content = content()
    }

    var body: some View {
        VStack(spacing: AppConfiguration.UI.largePadding) {
            Image(systemName: systemImage)
                .font(.system(size: 64))
                .foregroundColor(iconColor ?? .secondary.opacity(0.7))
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

            content
        }
        .padding(.vertical, AppConfiguration.UI.largePadding * 2)
        .padding(.horizontal, AppConfiguration.UI.cardPadding)
        .frame(maxWidth: .infinity)
    }
}

extension EmptyStateView where Content == AnyView {
    init(
        systemImage: String,
        title: String,
        message: String,
        iconColor: Color? = nil,
        actionTitle: String? = nil,
        action: (() -> Void)? = nil
    ) {
        self.init(systemImage: systemImage, title: title, message: message, iconColor: iconColor) {
            AnyView(
                Group {
                    if let actionTitle = actionTitle, let action = action {
                        Button(action: action) {
                            Label(actionTitle, systemImage: "plus")
                                .font(.headline)
                                .padding(.horizontal, AppConfiguration.UI.largePadding)
                                .padding(.vertical, AppConfiguration.UI.mediumPadding)
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                    } else {
                        EmptyView()
                    }
                }
            )
        }
    }
}

#Preview {
    EmptyStateView(
        systemImage: "person.3.fill",
        title: "No teams yet",
        message: "Create your first team to start organizing athletes and routines",
        actionTitle: "Create First Team"
    ) {}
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
