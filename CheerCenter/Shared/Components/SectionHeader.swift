import SwiftUI

/// A reusable section header component to standardize the uppercase, caption-sized,
/// secondary colored text pattern commonly used across the app.
public struct SectionHeader: View {
    let titleKey: LocalizedStringKey

    public init(_ titleKey: LocalizedStringKey) {
        self.titleKey = titleKey
    }

    public var body: some View {
        Text(titleKey)
            .font(.caption)
            .foregroundColor(.secondary)
            .textCase(.uppercase)
            .accessibilityAddTraits(.isHeader)
    }
}

#Preview {
    VStack(alignment: .leading, spacing: 16) {
        SectionHeader("Difficulty")
        SectionHeader("Category")
    }
    .padding()
}
