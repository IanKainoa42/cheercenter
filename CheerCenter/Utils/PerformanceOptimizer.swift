import Foundation
import CoreData
import SwiftUI

/// Performance optimization utilities to prevent UI freezing
@MainActor
class PerformanceOptimizer: ObservableObject {
    static let shared = PerformanceOptimizer()
    
    @Published private(set) var isPerformingHeavyOperation = false
    @Published private(set) var lastOperationTime: TimeInterval = 0
    
    private init() {}
    
    /// Execute a heavy operation on background thread with UI updates on main thread
    func performHeavyOperation<T>(
        operation: @escaping () -> T,
        completion: @escaping (T) -> Void
    ) {
        guard !isPerformingHeavyOperation else { return }
        
        isPerformingHeavyOperation = true
        let startTime = Date()
        
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let result = operation()
            let operationTime = Date().timeIntervalSince(startTime)
            
            DispatchQueue.main.async {
                self?.isPerformingHeavyOperation = false
                self?.lastOperationTime = operationTime
                completion(result)
            }
        }
    }
    
    /// Execute Core Data operation on background context
    func performCoreDataOperation<T>(
        context: NSManagedObjectContext,
        operation: @escaping (NSManagedObjectContext) -> T,
        completion: @escaping (T) -> Void
    ) {
        let backgroundContext = NSManagedObjectContext(concurrencyType: .privateQueueConcurrencyType)
        backgroundContext.parent = context
        
        backgroundContext.perform {
            let result = operation(backgroundContext)
            
            DispatchQueue.main.async {
                completion(result)
            }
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

/// Optimized FetchRequest builder
struct OptimizedFetchRequest {
    static func create<T: NSManagedObject>(
        entityName: String,
        predicate: NSPredicate? = nil,
        sortDescriptors: [NSSortDescriptor] = [],
        fetchLimit: Int = 0,
        relationshipKeyPathsForPrefetching: [String] = []
    ) -> NSFetchRequest<T> {
        let request = NSFetchRequest<T>(entityName: entityName)
        request.predicate = predicate
        request.sortDescriptors = sortDescriptors
        request.fetchLimit = fetchLimit
        request.relationshipKeyPathsForPrefetching = relationshipKeyPathsForPrefetching
        request.returnsObjectsAsFaults = false // Load objects immediately to avoid lazy loading
        return request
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
