import SwiftUI

// MARK: - Error Handling View

struct ErrorHandlingView<Content: View>: View {
    let content: Content
    let errorMessage: String?
    let isLoading: Bool
    let onRetry: (() -> Void)?
    
    init(
        errorMessage: String? = nil,
        isLoading: Bool = false,
        onRetry: (() -> Void)? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.errorMessage = errorMessage
        self.isLoading = isLoading
        self.onRetry = onRetry
        self.content = content()
    }
    
    var body: some View {
        Group {
            if let errorMessage = errorMessage {
                errorView(errorMessage)
            } else if isLoading {
                loadingView
            } else {
                content
            }
        }
    }
    
    private func errorView(_ message: String) -> some View {
        VStack(spacing: 20) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 50))
                .foregroundColor(.red)
            
            Text("Something went wrong")
                .font(.title2)
                .fontWeight(.bold)
            
            Text(message)
                .font(.body)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
            
            if let onRetry = onRetry {
                ActionButtonView(
                    title: "Try Again",
                    action: onRetry,
                    style: .primary
                )
                .padding(.horizontal)
            }
        }
        .padding()
    }
    
    private var loadingView: some View {
        VStack(spacing: 16) {
            ProgressView()
                .scaleEffect(1.2)
            
            Text("Loading...")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - View Extension

extension View {
    func withErrorHandling(
        errorMessage: String? = nil,
        isLoading: Bool = false,
        onRetry: (() -> Void)? = nil
    ) -> some View {
        ErrorHandlingView(
            errorMessage: errorMessage,
            isLoading: isLoading,
            onRetry: onRetry
        ) {
            self
        }
    }
}

// MARK: - Preview

#Preview {
    VStack(spacing: 20) {
        ErrorHandlingView(
            errorMessage: "Failed to load data",
            onRetry: { print("Retry tapped") }
        ) {
            Text("This would be the normal content")
        }
        
        ErrorHandlingView(isLoading: true) {
            Text("This would be the normal content")
        }
        
        ErrorHandlingView {
            Text("This is the normal content")
        }
    }
    .padding()
}
