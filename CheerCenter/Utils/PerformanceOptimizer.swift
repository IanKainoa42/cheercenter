import Foundation
import CoreData
import SwiftUI

/// Performance optimization utilities to prevent UI freezing
@MainActor
class PerformanceOptimizer: ObservableObject {
    static let shared = PerformanceOptimizer()
    
    @Published private(set) var isPerformingHeavyOperation = false
    @Published private(set) var lastOperationTime: TimeInterval = 0
    
    private let baseService: BaseCoreDataService
    
    private init() {
        self.baseService = BaseCoreDataService()
    }
    
    /// Execute a heavy operation on background thread with UI updates on main thread
    /// This is now a thin wrapper around BaseCoreDataService.performInBackground
    func performHeavyOperation<T>(
        operation: @escaping () throws -> T
    ) async throws -> T {
        guard !isPerformingHeavyOperation else { 
            throw NSError(domain: "PerformanceOptimizer", code: 1, userInfo: [NSLocalizedDescriptionKey: "Heavy operation already in progress"])
        }
        
        isPerformingHeavyOperation = true
        let startTime = Date()
        
        defer {
            isPerformingHeavyOperation = false
            lastOperationTime = Date().timeIntervalSince(startTime)
        }
        
        // Use BaseCoreDataService's performInBackground for consistency
        return try await baseService.performInBackground { _ in
            try operation()
        }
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
        // Cancel any existing timer
        debounceTimer?.invalidate()
        
        // Create new timer
        debounceTimer = Timer.scheduledTimer(withTimeInterval: delay, repeats: false) { _ in
            action()
        }
    }
    
    private var debounceTimer: Timer?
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
