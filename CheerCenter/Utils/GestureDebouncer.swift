import Foundation
import SwiftUI

/// Utility class for debouncing UI updates in gesture handlers to prevent performance issues
/// This is now a wrapper around the unified Debouncer class
@MainActor
class GestureDebouncer: ObservableObject {
    private let debouncer: Debouncer
    
    init(delay: TimeInterval = 0.1) {
        self.debouncer = Debouncer(delay: delay, minimumInterval: 0.05) // 50ms minimum between executions
    }
    
    /// Debounce a UI update operation with conflict prevention
    /// - Parameter operation: The UI update operation to debounce
    func debounce(_ operation: @escaping () -> Void) {
        debouncer.debounce(operation)
    }
    
    /// Cancel any pending debounced operations
    func cancel() {
        debouncer.cancel()
    }
    
    /// Execute immediately without debouncing (for critical operations)
    /// - Parameter operation: The operation to execute immediately
    func executeImmediately(_ operation: @escaping () -> Void) {
        debouncer.executeImmediately(operation)
    }
}

// Note: DebouncedGestureModifier and debouncedTapGesture extension are now defined in Debouncer.swift

/// High-performance gesture handler that avoids blocking the main thread
struct HighPerformanceGestureHandler {
    /// Execute a lightweight operation immediately and defer heavy work
    /// - Parameters:
    ///   - immediate: Lightweight operation to run immediately
    ///   - deferred: Heavy operation to run asynchronously
    static func execute<T>(
        immediate: @escaping () -> T,
        deferred: @escaping () -> Void
    ) -> T {
        let result = immediate()
        
        // Defer heavy work to avoid blocking gesture recognizer
        Task {
            await MainActor.run {
                deferred()
            }
        }
        
        return result
    }
    
    /// Execute Core Data operations asynchronously to avoid blocking gestures
    /// - Parameter operation: Core Data operation to execute
    static func executeCoreDataOperation(_ operation: @escaping () -> Void) {
        Task {
            await MainActor.run {
                operation()
            }
        }
    }
}
