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
    
    private let baseService: BaseCoreDataService
    
    private init() {
        self.baseService = BaseCoreDataService()
    }
    
    /// Execute a heavy operation on background thread with UI updates on main thread
    /// This is now a thin wrapper around BaseCoreDataService.performInBackground
    func performHeavyOperation<T>(
        operation: @escaping () throws -> T
    ) async throws -> T {
        // Set operation state and update busy flag
        isPerformingHeavyOperation = true
        updateBusyState()
        
        defer {
            isPerformingHeavyOperation = false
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
    
    /// Measure operation time and forward to PerformanceMonitor
    func measure<T>(label: String, operation: () throws -> T) throws -> T {
        return try PerformanceMonitor.measureTime(operation, label: label)
    }
}

/// Performance monitoring for debugging
struct PerformanceMonitor {
    static func measureTime<T>(_ operation: () throws -> T, label: String) throws -> T {
        let startTime = CFAbsoluteTimeGetCurrent()
        let result = try operation()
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
