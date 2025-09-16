import SwiftUI

struct ModalFormContainer<Content: View>: View {
    let title: String
    let primaryButtonTitle: String
    var primaryButtonDisabled: Bool = false
    var leadingButtonTitle: String = "Cancel"
    var leadingAction: (() -> Void)?
    var errorMessage: String?
    var isProcessing: Bool = false
    let primaryAction: () -> Void
    private let content: Content

    @Environment(\.dismiss) private var dismiss

    init(
        title: String,
        primaryButtonTitle: String,
        primaryButtonDisabled: Bool = false,
        leadingButtonTitle: String = "Cancel",
        leadingAction: (() -> Void)? = nil,
        errorMessage: String? = nil,
        isProcessing: Bool = false,
        primaryAction: @escaping () -> Void,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.primaryButtonTitle = primaryButtonTitle
        self.primaryButtonDisabled = primaryButtonDisabled
        self.leadingButtonTitle = leadingButtonTitle
        self.leadingAction = leadingAction
        self.errorMessage = errorMessage
        self.isProcessing = isProcessing
        self.primaryAction = primaryAction
        self.content = content()
    }

    var body: some View {
        NavigationStack {
            Form {
                if isProcessing {
                    Section {
                        HStack {
                            Spacer()
                            ProgressView()
                            Spacer()
                        }
                    }
                }

                if let errorMessage, !errorMessage.isEmpty {
                    Section {
                        Label(errorMessage, systemImage: "exclamationmark.triangle.fill")
                            .font(.footnote)
                            .foregroundColor(.red)
                            .multilineTextAlignment(.leading)
                            .accessibilityLabel("Error: \(errorMessage)")
                    }
                    .listRowBackground(Color.red.opacity(0.08))
                }

                content
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(leadingButtonTitle) {
                        if let leadingAction {
                            leadingAction()
                        } else {
                            dismiss()
                        }
                    }
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(primaryButtonTitle, action: primaryAction)
                        .disabled(primaryButtonDisabled || isProcessing)
                }
            }
        }
        .interactiveDismissDisabled(false)
    }
}

#Preview {
    ModalFormContainer(title: "Example", primaryButtonTitle: "Save", primaryAction: {}) {
        Section("Details") {
            Text("Content goes here")
        }
    }
}
