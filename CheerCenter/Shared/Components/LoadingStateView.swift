import SwiftUI

/// A standardized loading view for indicating ongoing operations or data fetching.
struct LoadingStateView: View {
    let message: String?
    var secondaryMessage: String?
    var tintColor: Color? = nil
    var scale: CGFloat = 1.2

    init(message: String? = nil, secondaryMessage: String? = nil, tintColor: Color? = nil, scale: CGFloat = 1.2) {
        self.message = message
        self.secondaryMessage = secondaryMessage
        self.tintColor = tintColor
        self.scale = scale
    }

    var body: some View {
        VStack(spacing: AppConfiguration.UI.mediumPadding) {
            if let tintColor {
                ProgressView()
                    .progressViewStyle(CircularProgressViewStyle(tint: tintColor))
                    .scaleEffect(scale)
            } else {
                ProgressView()
                    .scaleEffect(scale)
            }

            if let message {
                Text(message)
                    .font(.subheadline)
                    .foregroundColor(AppConfiguration.Colors.secondaryText)
            }

            if let secondaryMessage = secondaryMessage {
                Text(secondaryMessage)
                    .font(.caption)
                    .foregroundColor(AppConfiguration.Colors.secondaryText)
            }
        }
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
