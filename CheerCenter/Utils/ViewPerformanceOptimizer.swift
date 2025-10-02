import SwiftUI
import Foundation

/// Performance optimization utilities for SwiftUI views
/// Helps reduce unnecessary re-renders and improve UI responsiveness
@MainActor
class ViewPerformanceOptimizer: ObservableObject {
    static let shared = ViewPerformanceOptimizer()
    
    // Cache for expensive computations
    private var computationCache: [String: Any] = [:]
    private let cacheQueue = DispatchQueue(label: "ViewPerformanceOptimizer.cache", attributes: .concurrent)
    
    private init() {}
    
    /// Cache an expensive computation result
    /// - Parameters:
    ///   - key: Unique key for the computation
    ///   - value: The computed value to cache
    ///   - ttl: Time to live in seconds (default: 30)
    func cache<T>(key: String, value: T, ttl: TimeInterval = 30) {
        let cacheEntry = ViewCacheEntry(value: value, expiration: Date().addingTimeInterval(ttl))
        cacheQueue.async(flags: .barrier) {
            self.computationCache[key] = cacheEntry
        }
    }
    
    /// Retrieve a cached computation result
    /// - Parameter key: The cache key
    /// - Returns: The cached value if it exists and hasn't expired
    func getCached<T>(key: String, as type: T.Type) -> T? {
        return cacheQueue.sync {
            guard let entry = computationCache[key] as? ViewCacheEntry<T>,
                  entry.expiration > Date() else {
                // Remove expired entry
                computationCache.removeValue(forKey: key)
                return nil
            }
            return entry.value
        }
    }
    
    /// Clear all cached computations
    func clearCache() {
        cacheQueue.async(flags: .barrier) {
            self.computationCache.removeAll()
        }
    }
    
    /// Clear expired cache entries
    func clearExpiredCache() {
        cacheQueue.async(flags: .barrier) {
            let now = Date()
            self.computationCache = self.computationCache.filter { _, value in
                if let entry = value as? ViewCacheEntry<Any> {
                    return entry.expiration > now
                }
                return true
            }
        }
    }
}

/// Cache entry with expiration
private struct ViewCacheEntry<T> {
    let value: T
    let expiration: Date
}

/// View modifier for performance optimization
struct PerformanceOptimized: ViewModifier {
    let cacheKey: String
    let computation: () -> Any
    let ttl: TimeInterval
    
    @StateObject private var optimizer = ViewPerformanceOptimizer.shared
    @State private var cachedValue: Any?
    @State private var isComputing = false
    
    init(cacheKey: String, ttl: TimeInterval = 30, computation: @escaping () -> Any) {
        self.cacheKey = cacheKey
        self.ttl = ttl
        self.computation = computation
    }
    
    func body(content: Content) -> some View {
        content
            .onAppear {
                loadCachedValue()
            }
            .onChange(of: cacheKey) { _ in
                loadCachedValue()
            }
    }
    
    private func loadCachedValue() {
        if let cached = optimizer.getCached(key: cacheKey, as: Any.self) {
            cachedValue = cached
        } else if !isComputing {
            isComputing = true
            Task {
                let result = computation()
                await MainActor.run {
                    optimizer.cache(key: cacheKey, value: result, ttl: ttl)
                    cachedValue = result
                    isComputing = false
                }
            }
        }
    }
}

/// View extension for easy performance optimization
extension View {
    /// Apply performance optimization with caching
    /// - Parameters:
    ///   - cacheKey: Unique key for caching
    ///   - ttl: Time to live in seconds
    ///   - computation: The expensive computation to cache
    /// - Returns: View with performance optimization applied
    func performanceOptimized(
        cacheKey: String,
        ttl: TimeInterval = 30,
        computation: @escaping () -> Any
    ) -> some View {
        self.modifier(PerformanceOptimized(cacheKey: cacheKey, ttl: ttl, computation: computation))
    }
}

/// Debounced state for reducing frequent updates
@propertyWrapper
struct DebouncedState<T>: DynamicProperty {
    @State private var value: T
    @State private var task: Task<Void, Never>?
    
    private let delay: TimeInterval
    
    var wrappedValue: T {
        get { value }
        nonmutating set {
            task?.cancel()
            task = Task {
                try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
                await MainActor.run {
                    self.value = newValue
                }
            }
        }
    }
    
    init(wrappedValue: T, delay: TimeInterval = 0.3) {
        self.value = wrappedValue
        self.delay = delay
    }
}

/// Throttled state for limiting update frequency
@propertyWrapper
struct ThrottledState<T>: DynamicProperty {
    @State private var value: T
    @State private var lastUpdate: Date = Date()
    
    private let interval: TimeInterval
    
    var wrappedValue: T {
        get { value }
        nonmutating set {
            let now = Date()
            if now.timeIntervalSince(lastUpdate) >= interval {
                value = newValue
                lastUpdate = now
            }
        }
    }
    
    init(wrappedValue: T, interval: TimeInterval = 0.1) {
        self.value = wrappedValue
        self.interval = interval
    }
}
