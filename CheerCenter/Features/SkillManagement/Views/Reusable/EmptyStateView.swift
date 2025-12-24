import SwiftUI

struct EmptyStateView: View {
    let systemImage: String
    let title: String
    let message: String
    var actionTitle: String?
    var action: (() -> Void)?

    var body: some View {
        VStack(spacing: AppConfiguration.UI.largePadding) {
            Image(systemName: systemImage)
                .font(.system(size: 64))
                .foregroundColor(.secondary.opacity(0.7))
                .accessibilityHidden(true)

            VStack(spacing: AppConfiguration.UI.smallPadding) {
                Text(title)
                    .font(.title2)
                    .fontWeight(.semibold)
                    .multilineTextAlignment(.center)

                Text(message)
                    .font(.body)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, AppConfiguration.UI.largePadding * 1.33)
            }

            if let actionTitle = actionTitle, let action = action {
                Button(action: action) {
                    Label(actionTitle, systemImage: "plus")
                        .font(.headline)
                        .padding(.horizontal, AppConfiguration.UI.largePadding)
                        .padding(.vertical, AppConfiguration.UI.mediumPadding)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
            }
        }
        .padding(.vertical, AppConfiguration.UI.largePadding * 2)
        .padding(.horizontal, AppConfiguration.UI.cardPadding)
        .frame(maxWidth: .infinity)
    }
}

#Preview {
    EmptyStateView(
        systemImage: "person.3.fill",
        title: "No teams yet",
        message: "Create your first team to start organizing athletes and routines",
        actionTitle: "Create First Team"
    )
}
