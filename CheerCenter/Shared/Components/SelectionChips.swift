import SwiftUI

/// A reusable chip component for selection (e.g. athletes, groups).
/// Used in "Rapid Entry" forms where a grid of options is preferred over a picker.
struct SelectionChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.caption)
                .fontWeight(isSelected ? .semibold : .regular)
                .foregroundColor(isSelected ? .white : .primary)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(isSelected ? AppConfiguration.Colors.primary : AppConfiguration.Colors.secondaryBackground)
                .cornerRadius(AppConfiguration.UI.largeCornerRadius)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : [.isButton])
        .accessibilityLabel(title)
    }
}

#Preview {
    HStack {
        SelectionChip(title: "Selected", isSelected: true, action: {})
        SelectionChip(title: "Unselected", isSelected: false, action: {})
    }
    .padding()
}
