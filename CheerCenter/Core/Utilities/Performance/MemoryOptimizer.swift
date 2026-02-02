//
//  MemoryOptimizer.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import CoreData
import Foundation
import SwiftUI

/// Memory optimization utilities for handling large datasets efficiently
@MainActor
class MemoryOptimizer: ObservableObject {
    static let shared = MemoryOptimizer()
    
    // Memory pressure monitoring
    @Published private(set) var memoryPressureLevel: AppMemoryPressureLevel = .normal
    private var memoryWarningObserver: NSObjectProtocol?
    
    // Cache management
    private var activeCaches: Set<String> = []
    
    private init() {
        setupMemoryWarningObserver()
    }
    
    deinit {
        if let observer = memoryWarningObserver {
            NotificationCenter.default.removeObserver(observer)
        }
    }
    
    // MARK: - Memory Pressure Monitoring
    
    private func setupMemoryWarningObserver() {
        #if canImport(UIKit)
        memoryWarningObserver = NotificationCenter.default.addObserver(
            forName: UIApplication.didReceiveMemoryWarningNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                await self?.handleMemoryWarning()
            }
        }
        #endif
    }
    
    @MainActor
    private func handleMemoryWarning() async {
        memoryPressureLevel = .high
        clearAllCaches()
        // BackgroundContextPool.shared.clearPool() // Commented out to avoid circular dependency
        
        // Reset memory pressure after a delay
        Task { [weak self] in
            try? await Task.sleep(nanoseconds: 5_000_000_000) // 5 seconds
            await MainActor.run {
                self?.memoryPressureLevel = .normal
            }
        }
    }
    
    // MARK: - Cache Management
    
    /// Register a cache for memory management
    func registerCache(_ cacheKey: String) {
        Task { @MainActor [weak self] in
            self?.activeCaches.insert(cacheKey)
        }
    }
    
    /// Unregister a cache
    func unregisterCache(_ cacheKey: String) {
        Task { @MainActor [weak self] in
            self?.activeCaches.remove(cacheKey)
        }
    }
    
    /// Clear all registered caches
    func clearAllCaches() {
        Task { @MainActor [weak self] in
            guard let self else { return }
            // Notify all active caches to clear
            for cacheKey in self.activeCaches {
                NotificationCenter.default.post(name: .clearCache, object: cacheKey)
            }
        }
    }
    
    // MARK: - Data Processing Optimization
    
    /// Process large arrays in chunks to avoid memory spikes
    static func processInChunks<T, R>(
        _ items: [T],
        chunkSize: Int = 100,
        processor: @escaping ([T]) -> [R]
    ) -> [R] {
        var results: [R] = []
        results.reserveCapacity(items.count)
        
        for chunk in items.chunked(into: chunkSize) {
            let chunkResults = processor(chunk)
            results.append(contentsOf: chunkResults)
        }
        
        return results
    }
    
    /// Process large arrays asynchronously in chunks
    static func processInChunksAsync<T, R>(
        _ items: [T],
        chunkSize: Int = 100,
        processor: @escaping ([T]) async -> [R]
    ) async -> [R] {
        var results: [R] = []
        results.reserveCapacity(items.count)
        
        for chunk in items.chunked(into: chunkSize) {
            let chunkResults = await processor(chunk)
            results.append(contentsOf: chunkResults)
        }
        
        return results
    }
}

// MARK: - Memory Pressure Levels

enum AppMemoryPressureLevel {
    case normal
    case high
    case critical
}

// MARK: - Array Chunking Extension

extension Array {
    func chunked(into size: Int) -> [[Element]] {
        stride(from: 0, to: count, by: size)
            .map { Array(self[$0..<Swift.min($0 + size, count)]) }
    }
}

// MARK: - Cache Clear Notification

extension Notification.Name {
    static let clearCache = Notification.Name("MemoryOptimizer.clearCache")
}

// MARK: - Lazy Loading Utilities

/// Lazy loading wrapper for expensive computations
@propertyWrapper
struct LazyLoaded<T> {
    private var _value: T?
    private let computation: () -> T
    
    var wrappedValue: T {
        mutating get {
            if let value = _value {
                return value
            } else {
                let value = computation()
                _value = value
                return value
            }
        }
    }
    
    init(wrappedValue: T? = nil, computation: @escaping () -> T) {
        self._value = wrappedValue
        self.computation = computation
    }
    
    mutating func reset() {
        _value = nil
    }
}

// MARK: - Memory-Efficient Data Structures

/// Memory-efficient set that only stores unique values
struct MemoryEfficientSet<Element: Hashable> {
    private var storage: [Element: Void] = [:]
    
    var count: Int { storage.count }
    var isEmpty: Bool { storage.isEmpty }
    
    mutating func insert(_ element: Element) {
        storage[element] = ()
    }
    
    mutating func remove(_ element: Element) {
        storage.removeValue(forKey: element)
    }
    
    func contains(_ element: Element) -> Bool {
        storage[element] != nil
    }
    
    var elements: [Element] {
        Array(storage.keys)
    }
}

// MARK: - Core Data Memory Optimization

extension NSManagedObjectContext {
    /// Reset context to free memory
    func resetMemory() {
        reset()
    }
    
    /// Refresh all objects to free memory
    func refreshAllObjects() {
        // Refresh all objects in the context to free memory
        for object in registeredObjects {
            refresh(object, mergeChanges: false)
        }
    }
}

// MARK: - View Memory Management

extension View {
    /// Apply memory optimization to a view
    func memoryOptimized() -> some View {
        self
            .onReceive(NotificationCenter.default.publisher(for: .clearCache)) { _ in
                // View can respond to memory pressure
            }
    }
}
