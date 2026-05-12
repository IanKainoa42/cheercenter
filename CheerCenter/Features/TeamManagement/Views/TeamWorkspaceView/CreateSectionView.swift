import SwiftUI

struct CreateSectionView: View {
    let routine: Routine?
    var isCreatingSequence: Bool = false
    let onComplete: (String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var sectionName = ""
    @State private var errorMessage: String?

    private var navTitle: String { isCreatingSequence ? "New Sequence" : "New Section" }
    private let commonSectionNames = ["Elite", "Max", "Coed", "2-man", "Baskets"]

    var body: some View {
        ModalFormContainer(
            title: navTitle,
            primaryButtonTitle: "Create",
            primaryButtonDisabled: sectionName.isEmpty,
            errorMessage: errorMessage,
            primaryAction: createSection
        ) {
            SwiftUI.Section("Section Name") {
                TextField("Enter section name", text: $sectionName)
                    .autocapitalization(.sentences)
                    .autocorrectionDisabled()
            }

            SwiftUI.Section("Common Sections") {
                ForEach(commonSectionNames, id: \.self) { name in
                    Button(action: {
                        sectionName = name
                    }) {
                        HStack {
                            Text(name)
                                .foregroundColor(.primary)
                            Spacer()
                            Image(systemName: sectionName == name ? "checkmark.circle.fill" : "circle")
                                .foregroundColor(sectionName == name ? AppConfiguration.Colors.primary : .gray)
                                .accessibilityHidden(true)
                        }
                    }
                }
            }
        }
    }

    private func createSection() {
        guard routine != nil, !sectionName.isEmpty else {
            errorMessage = "Please enter a valid section name."
            return
        }

        // The logic for creating a section is handled by adding a skill to it.
        // Here, we just pass the chosen name back.
        onComplete(sectionName)
        dismiss()
    }
}
