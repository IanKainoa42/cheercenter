import Foundation
import SwiftUI

/// Utility class for debouncing UI updates in gesture handlers to prevent performance issues
@MainActor
class GestureDebouncer: ObservableObject {
    private var workItem: DispatchWorkItem?
    private let delay: TimeInterval
    private var lastExecutionTime: Date = Date.distantPast
    private let minimumInterval: TimeInterval = 0.05 // 50ms minimum between executions
    
    init(delay: TimeInterval = 0.1) {
        self.delay = delay
    }
    
    /// Debounce a UI update operation with conflict prevention
    /// - Parameter operation: The UI update operation to debounce
    func debounce(_ operation: @escaping () -> Void) {
        // Prevent rapid-fire executions
        let now = Date()
        if now.timeIntervalSince(lastExecutionTime) < minimumInterval {
            return
        }
        
        // Cancel any existing work item
        workItem?.cancel()
        
        // Create new work item with timeout protection
        workItem = DispatchWorkItem { [weak self] in
            self?.lastExecutionTime = Date()
            operation()
        }
        
        // Schedule the work item with delay
        if let workItem = workItem {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: workItem)
        }
    }
    
    /// Cancel any pending debounced operations
    func cancel() {
        workItem?.cancel()
        workItem = nil
    }
    
    /// Execute immediately without debouncing (for critical operations)
    /// - Parameter operation: The operation to execute immediately
    func executeImmediately(_ operation: @escaping () -> Void) {
        cancel()
        lastExecutionTime = Date()
        operation()
    }
}

/// View modifier for debouncing gesture operations
struct DebouncedGestureModifier: ViewModifier {
    @StateObject private var debouncer = GestureDebouncer()
    let delay: TimeInterval
    let operation: () -> Void
    
    func body(content: Content) -> some View {
        content
            .onTapGesture {
                debouncer.debounce(operation)
            }
    }
}

// Note: debouncedTapGesture extension is defined in GestureConfiguration.swift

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
