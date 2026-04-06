import SwiftUI

/// A standardized label for form inputs, ensuring consistent font, weight, and color.
/// Replaces manual `Text(...).font(.caption).fontWeight(.medium).foregroundColor(.secondary)` scattered throughout the codebase.
struct FormFieldLabel: View {
    let title: String
    var isRequired: Bool

    init(_ title: String, isRequired: Bool = false) {
        self.title = title
        self.isRequired = isRequired
    }

    var body: some View {
        Text(isRequired ? "\(title) *" : title)
            .font(.caption)
            .fontWeight(.medium)
            .foregroundColor(.secondary)
    }
}

#Preview {
    VStack(alignment: .leading, spacing: 10) {
        FormFieldLabel("Team Name", isRequired: true)
        TextField("Enter team name", text: .constant(""))
            .textFieldStyle(.roundedBorder)

        FormFieldLabel("Description")
        TextField("Enter description", text: .constant(""))
            .textFieldStyle(.roundedBorder)
    }
    .padding()
}
