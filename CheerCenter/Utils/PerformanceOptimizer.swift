import Foundation
import CoreData
import SwiftUI

/// Performance optimization utilities to prevent UI freezing
@MainActor
class PerformanceOptimizer: ObservableObject {
    static let shared = PerformanceOptimizer()
    
    // Only expose UI-relevant state
    @Published private(set) var isBusy = false
    
    // Internal state that doesn't need to trigger UI updates
    private var isPerformingHeavyOperation = false
    private var lastOperationTime: TimeInterval = 0
    
    private let baseService: BaseCoreDataService
    private let debouncer = Debouncer(delay: 0.1)
    
    private init() {
        self.baseService = BaseCoreDataService()
    }
    
    /// Execute a heavy operation on background thread with UI updates on main thread
    /// This is now a thin wrapper around BaseCoreDataService.performInBackground
    func performHeavyOperation<T>(
        operation: @escaping () throws -> T
    ) async throws -> T {
        // Remove the blocking guard - allow concurrent operations
        // The background context pool will handle concurrency properly
        
        let startTime = Date()
        
        // Set operation state but don't trigger UI updates unless needed
        isPerformingHeavyOperation = true
        updateBusyState()
        
        defer {
            isPerformingHeavyOperation = false
            lastOperationTime = Date().timeIntervalSince(startTime)
            updateBusyState()
        }
        
        // Use BaseCoreDataService's performInBackground for consistency
        return try await baseService.performInBackground { _ in
            try operation()
        }
    }
    
    /// Update the busy state based on internal flags
    /// Only triggers UI updates when the busy state actually changes
    private func updateBusyState() {
        let shouldBeBusy = isPerformingHeavyOperation
        if isBusy != shouldBeBusy {
            isBusy = shouldBeBusy
        }
    }
    
    /// Get the last operation time (for debug purposes)
    /// This doesn't trigger UI updates
    var debugLastOperationTime: TimeInterval {
        return lastOperationTime
    }
    
    /// Check if currently performing heavy operation (for debug purposes)
    /// This doesn't trigger UI updates
    var debugIsPerformingHeavyOperation: Bool {
        return isPerformingHeavyOperation
    }
    
    /// Execute Core Data operation on background context
    /// This is now a thin wrapper around BaseCoreDataService.performInBackground
    func performCoreDataOperation<T>(
        context: NSManagedObjectContext,
        operation: @escaping (NSManagedObjectContext) throws -> T
    ) async throws -> T {
        return try await baseService.performInBackground { backgroundContext in
            try operation(backgroundContext)
        }
    }
    
    /// Debounce UI updates to prevent excessive re-renders
    func debounceUpdate(delay: TimeInterval = 0.1, action: @escaping () -> Void) {
        // Use unified debouncer for consistency
        if delay != debouncer.delay {
            // Create temporary debouncer for custom delay
            let customDebouncer = Debouncer(delay: delay)
            customDebouncer.debounce(action)
        } else {
            debouncer.debounce(action)
        }
    }
    
    /// Cancel any pending debounced updates
    func cancelDebounce() {
        debouncer.cancel()
    }
}

/// Performance monitoring for debugging
struct PerformanceMonitor {
    static func measureTime<T>(_ operation: () -> T, label: String) -> T {
        let startTime = CFAbsoluteTimeGetCurrent()
        let result = operation()
        let timeElapsed = CFAbsoluteTimeGetCurrent() - startTime
        
        if timeElapsed > 0.016 { // More than one frame (60fps)
            print("⚠️ Performance: \(label) took \(String(format: "%.3f", timeElapsed))s")
        }
        
        return result
    }
    
    static func logMainThreadBlocking(_ operation: String) {
        print("🚨 Main thread blocking operation: \(operation)")
    }
}


/// Lazy loading wrapper for expensive data
@MainActor
@propertyWrapper
struct LazyLoaded<T> {
    private var _value: T?
    private let loader: () -> T
    
    var wrappedValue: T {
        mutating get {
            if _value == nil {
                _value = loader()
            }
            return _value!
        }
    }
    
    init(wrappedValue: @escaping @autoclosure () -> T) {
        self.loader = wrappedValue
    }
    
    mutating func reset() {
        _value = nil
    }
}
