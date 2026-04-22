import SwiftUI

/// A standardized label for displaying secondary information, helper text, or descriptions.
/// Ensures consistent styling (color, font) across the application.
struct SecondaryLabel: View {
    let text: String
    var icon: String?
    var font: Font = .caption

    var body: some View {
        HStack(spacing: 4) {
            if let icon = icon {
                Image(systemName: icon)
                    .accessibilityHidden(true)
            }
            if !text.isEmpty {
                Text(text)
            }
        }
        .font(font)
        .foregroundColor(.secondary)
    }
}

#Preview {
    VStack(spacing: 20) {
        SecondaryLabel(text: "Standard caption text")
        SecondaryLabel(text: "With an icon", icon: "info.circle")
        SecondaryLabel(text: "Larger body text", font: .body)
    }
}
