//
//  SwiftUIOptimizer.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import SwiftUI

/// Performance optimization utilities for SwiftUI views
/// Provides caching, debouncing, and throttling capabilities to improve UI responsiveness
/// and reduce unnecessary re-renders in complex views.
@MainActor
class SwiftUIOptimizer: ObservableObject {
    static let shared = SwiftUIOptimizer()
    
    // MARK: - Constants
    enum Defaults {
        static let ttl: TimeInterval = 30.0
        static let debounceDelay: TimeInterval = 0.3
        static let throttleInterval: TimeInterval = 0.1
        static let maxCacheSize = 100
    }
    
    // MARK: - Cache Management
    private var cache: [String: ViewCacheEntry] = [:]
    private var accessOrder: [String] = [] // For LRU eviction
    
    private init() {}
    
    // MARK: - Public Cache Methods
    
    /// Cache an expensive computation result with automatic LRU eviction
    /// - Parameters:
    ///   - key: Unique key for the computation
    ///   - value: The computed value to cache
    ///   - ttl: Time to live in seconds (default: 30)
    func cache<T>(key: String, value: T, ttl: TimeInterval = Defaults.ttl) {
        // ⚡ Bolt: Use CFAbsoluteTimeGetCurrent() instead of Date() to avoid object allocation overhead
        let cacheEntry = ViewCacheEntry(value: value, expiration: CFAbsoluteTimeGetCurrent() + ttl)
        
        // Update access order for LRU
        if let index = accessOrder.firstIndex(of: key) {
            accessOrder.remove(at: index)
        }
        accessOrder.append(key)
        
        cache[key] = cacheEntry
        
        // Enforce cache size limit
        if cache.count > Defaults.maxCacheSize {
            evictOldestEntry()
        }
    }
    
    /// Retrieve a cached computation result
    /// - Parameter key: The cache key
    /// - Returns: The cached value if it exists and hasn't expired
    func getCached<T>(key: String, as type: T.Type) -> T? {
        guard let entry = cache[key] else { return nil }
        
        // Check expiration
        // ⚡ Bolt: Use CFAbsoluteTimeGetCurrent() instead of Date()
        if entry.expiration <= CFAbsoluteTimeGetCurrent() {
            removeCacheEntry(key: key)
            return nil
        }
        
        // Update access order for LRU
        if let index = accessOrder.firstIndex(of: key) {
            accessOrder.remove(at: index)
            accessOrder.append(key)
        }
        
        return entry.value as? T
    }
    
    /// Invalidate a specific cache entry
    /// - Parameter key: The cache key to invalidate
    func invalidateCache(key: String) {
        removeCacheEntry(key: key)
    }
    
    /// Clear all cached computations
    func clearAllCache() {
        cache.removeAll()
        accessOrder.removeAll()
    }
    
    /// Clear expired cache entries
    func clearExpiredCache() {
        // ⚡ Bolt: Use CFAbsoluteTimeGetCurrent() instead of Date()
        let now = CFAbsoluteTimeGetCurrent()
        let expiredKeys = cache.compactMap { key, entry in
            entry.expiration <= now ? key : nil
        }
        
        for key in expiredKeys {
            removeCacheEntry(key: key)
        }
    }
    
    /// Get cache statistics for monitoring
    func getCacheStats() -> ViewCacheStats {
        // ⚡ Bolt: Use CFAbsoluteTimeGetCurrent() instead of Date()
        let now = CFAbsoluteTimeGetCurrent()
        // ⚡ Bolt: Replace lazy filter count with native loop to avoid abstraction overhead
        var expiredCount = 0
        for entry in cache.values where entry.expiration <= now {
            expiredCount += 1
        }
        let activeCount = cache.count - expiredCount
        
        return ViewCacheStats(
            totalEntries: cache.count,
            activeEntries: activeCount,
            expiredEntries: expiredCount,
            oldestEntry: accessOrder.first,
            newestEntry: accessOrder.last
        )
    }
    
    // MARK: - Private Methods
    
    private func removeCacheEntry(key: String) {
        cache.removeValue(forKey: key)
        if let index = accessOrder.firstIndex(of: key) {
            accessOrder.remove(at: index)
        }
    }
    
    private func evictOldestEntry() {
        guard let oldestKey = accessOrder.first else { return }
        removeCacheEntry(key: oldestKey)
    }
}

// MARK: - Supporting Types

/// Cache entry with expiration and value
private struct ViewCacheEntry {
    let value: Any
    let expiration: CFAbsoluteTime
}

/// Cache statistics for monitoring
public struct ViewCacheStats {
    let totalEntries: Int
    let activeEntries: Int
    let expiredEntries: Int
    let oldestEntry: String?
    let newestEntry: String?
}

// MARK: - Property Wrappers

/// Debounced state for reducing frequent updates
/// Delays state updates until a specified time has passed since the last change
@propertyWrapper
struct DebouncedState<T>: DynamicProperty {
    @State private var value: T
    @State private var task: Task<Void, Never>?
    
    private let delay: TimeInterval
    
    var wrappedValue: T {
        get { value }
        nonmutating set {
            // Cancel previous task
            task?.cancel()
            
            // Create new delayed task
            task = Task {
                do {
                    try await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
                    
                    // Check if task was cancelled
                    guard !Task.isCancelled else { return }
                    
                    await MainActor.run {
                        self.value = newValue
                    }
                } catch {
                    // Task was cancelled or failed
                    return
                }
            }
        }
    }
    
    init(wrappedValue: T, delay: TimeInterval = SwiftUIOptimizer.Defaults.debounceDelay) {
        self.value = wrappedValue
        self.delay = delay
    }
}

/// Throttled state for limiting update frequency
/// Limits state updates to occur at most once per specified interval
@propertyWrapper
struct ThrottledState<T>: DynamicProperty {
    @State private var value: T
    @State private var lastUpdate: CFAbsoluteTime = CFAbsoluteTimeGetCurrent()
    
    private let interval: TimeInterval
    
    var wrappedValue: T {
        get { value }
        nonmutating set {
            let now = CFAbsoluteTimeGetCurrent()
            if (now - lastUpdate) >= interval {
                value = newValue
                lastUpdate = now
            }
        }
    }
    
    init(wrappedValue: T, interval: TimeInterval = SwiftUIOptimizer.Defaults.throttleInterval) {
        self.value = wrappedValue
        self.interval = interval
    }
}

// MARK: - View Extensions

extension View {
    /// Apply caching to expensive computations
    /// - Parameters:
    ///   - cacheKey: Unique key for caching
    ///   - ttl: Time to live in seconds
    ///   - computation: The expensive computation to cache
    /// - Returns: View with caching applied
    func withCaching<T>(
        cacheKey: String,
        ttl: TimeInterval = SwiftUIOptimizer.Defaults.ttl,
        computation: @escaping () -> T
    ) -> some View {
        self.onAppear {
            let optimizer = SwiftUIOptimizer.shared
            if optimizer.getCached(key: cacheKey, as: T.self) == nil {
                let result = computation()
                optimizer.cache(key: cacheKey, value: result, ttl: ttl)
            }
        }
    }
}
