import SwiftUI

public struct ModalFormContainer<Content: View>: View {
    let title: String
    let primaryButtonTitle: String
    var primaryButtonDisabled: Bool = false
    var leadingButtonTitle: String = "Cancel"
    var leadingAction: (() -> Void)?
    var errorMessage: String?
    var isProcessing: Bool = false
    var embedInNavigationStack: Bool = true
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
        embedInNavigationStack: Bool = true,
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
        self.embedInNavigationStack = embedInNavigationStack
        self.primaryAction = primaryAction
        self.content = content()
    }

    @ViewBuilder
    private var formContent: some View {
        Form {
            if isProcessing {
                    SwiftUI.Section {
                        LoadingStateView()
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
                        .fontWeight(.bold)
                        .disabled(primaryButtonDisabled || isProcessing)
                }
            }
        }
        .interactiveDismissDisabled() // Prevent accidental swipe-to-dismiss data loss
    }

    public var body: some View {
        if embedInNavigationStack {
            NavigationStack {
                formContent
            }
        } else {
            formContent
        }
    }
}

#Preview {
    ModalFormContainer(
        title: "Example",
        primaryButtonTitle: "Create Entity",
        primaryAction: {}
    ) {
        SwiftUI.Section {
            Text("Content goes here")
        }
    }
}
