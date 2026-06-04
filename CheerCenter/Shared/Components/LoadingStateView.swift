import SwiftUI

/// A standardized loading view for indicating ongoing operations or data fetching.
struct LoadingStateView: View {
    var message: String? = nil
    var secondaryMessage: String?
    var tintColor: Color? = nil
    var scale: CGFloat = 1.2

    private var accessibilityLabelText: String {
        let parts = [message, secondaryMessage].compactMap { $0 }
        return parts.isEmpty ? "Loading" : parts.joined(separator: ", ")
    }

    var body: some View {
        VStack(spacing: AppConfiguration.UI.mediumPadding) {
            if let tintColor {
                ProgressView()
                    .progressViewStyle(CircularProgressViewStyle(tint: tintColor))
                    .scaleEffect(scale)
                    .accessibilityHidden(true)
            } else {
                ProgressView()
                    .scaleEffect(scale)
                    .accessibilityHidden(true)
            }

            if let message {
                Text(message)
                    .font(.subheadline)
                    .foregroundStyle(AppConfiguration.Colors.secondaryText)
            }

            if let secondaryMessage = secondaryMessage {
                Text(secondaryMessage)
                    .font(.caption)
                    .foregroundStyle(AppConfiguration.Colors.secondaryText)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityLabelText)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }
}

#Preview {
    Group {
        LoadingStateView(message: "Loading skills...")
        LoadingStateView(
            message: "Calculating Analytics...",
            secondaryMessage: "Analyzing performance data...",
            tintColor: .blue
        )
    }
}
