import SwiftUI

public struct ModalFormContainer<Content: View>: View {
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

    public init(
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

    public var body: some View {
        NavigationStack {
            Form {
                if isProcessing {
                    SwiftUI.Section {
                        HStack {
                            Spacer()
                            LoadingStateView(message: "Processing...", scale: 1.0)
                            Spacer()
                        }
                    }
                }

                if let errorMessage, !errorMessage.isEmpty {
                    SwiftUI.Section {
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
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                #if os(iOS)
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
                #else
                ToolbarItem(placement: .cancellationAction) {
                    Button(leadingButtonTitle) {
                        if let leadingAction {
                            leadingAction()
                        } else {
                            dismiss()
                        }
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button(primaryButtonTitle, action: primaryAction)
                        .disabled(primaryButtonDisabled || isProcessing)
                }
                #endif
            }
        }
        .interactiveDismissDisabled(false)
    }
}

#Preview {
    ModalFormContainer(
        title: "Example",
        primaryButtonTitle: "Save",
        primaryAction: {}
    ) {
        SwiftUI.Section {
            Text("Content goes here")
        }
    }
}
