//
//  AdvancedCache.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import Combine
import Foundation

// MARK: - Cache Entry
struct CacheEntry<T: Codable>: Codable {
    let value: T
    let timestamp: Date
    let expirationDate: Date?
    let accessCount: Int
    
    var isExpired: Bool {
        guard let expirationDate = expirationDate else { return false }
        return Date() > expirationDate
    }
    
    init(value: T, expirationInterval: TimeInterval? = nil) {
        self.value = value
        self.timestamp = Date()
        self.expirationDate = expirationInterval.map { Date().addingTimeInterval($0) }
        self.accessCount = 0
    }
}

// MARK: - Cache Policy
enum CachePolicy {
    case memoryOnly
    case diskOnly
    case memoryAndDisk
    case neverCache
}

// MARK: - Cache Configuration
struct AdvancedCacheConfiguration {
    let maxMemoryItems: Int
    let maxDiskSize: Int // in bytes
    let defaultExpirationInterval: TimeInterval?
    let cleanupInterval: TimeInterval
    let policy: CachePolicy
    
    static let `default` = AdvancedCacheConfiguration(
        maxMemoryItems: 100,
        maxDiskSize: 50 * 1_024 * 1_024, // 50MB
        defaultExpirationInterval: 300, // 5 minutes
        cleanupInterval: 60, // 1 minute
        policy: .memoryAndDisk
    )
}

// MARK: - Advanced Cache Protocol
protocol AdvancedCacheProtocol: AnyObject {
    associatedtype Key: Hashable
    associatedtype Value: Codable
    
    func set(_ value: Value, forKey key: Key, expirationInterval: TimeInterval?)
    func get(forKey key: Key) -> Value?
    func remove(forKey key: Key)
    func removeAll()
    func clearExpired()
    func getStats() -> CacheStats
}

// MARK: - Cache Stats
struct CacheStats {
    var memoryHitCount: Int
    var memoryMissCount: Int
    var diskHitCount: Int
    var diskMissCount: Int
    var totalMemorySize: Int
    var totalDiskSize: Int
    var itemCount: Int
    
    var hitRate: Double {
        let totalHits = memoryHitCount + diskHitCount
        let totalRequests = totalHits + memoryMissCount + diskMissCount
        return totalRequests > 0 ? Double(totalHits) / Double(totalRequests) : 0
    }
}

// MARK: - Advanced Cache Implementation
class AdvancedCache<Key: Hashable & Codable, Value: Codable>: AdvancedCacheProtocol {
    private var memoryCache: [Key: CacheEntry<Value>] = [:]
    private var diskCache: DiskCache<Key, Value>
    private let configuration: AdvancedCacheConfiguration
    private let queue = DispatchQueue(label: "com.cheercenter.cache", qos: .utility)
    private var cleanupTimer: DispatchSourceTimer?
    
    private var stats = CacheStats(
        memoryHitCount: 0,
        memoryMissCount: 0,
        diskHitCount: 0,
        diskMissCount: 0,
        totalMemorySize: 0,
        totalDiskSize: 0,
        itemCount: 0
    )
    
    init(configuration: AdvancedCacheConfiguration = .default) {
        self.configuration = configuration
        self.diskCache = DiskCache<Key, Value>(maxSize: configuration.maxDiskSize)
        startCleanupTimer()
    }
    
    deinit {
        cleanupTimer?.setEventHandler(handler: nil)
        cleanupTimer?.cancel()
        cleanupTimer = nil
    }
    
    // MARK: - Public Interface
    
    func set(_ value: Value, forKey key: Key, expirationInterval: TimeInterval? = nil) {
        queue.async { [weak self] in
            self?.setValue(value, forKey: key, expirationInterval: expirationInterval)
        }
    }
    
    func get(forKey key: Key) -> Value? { queue.sync { getValue(forKey: key) } }
    
    func remove(forKey key: Key) {
        queue.async { [weak self] in
            self?.removeValue(forKey: key)
        }
    }
    
    func removeAll() {
        queue.async { [weak self] in
            self?.memoryCache.removeAll()
            self?.diskCache.removeAll()
            self?.updateStats()
        }
    }
    
    func clearExpired() {
        queue.async { [weak self] in
            self?.clearExpiredEntries()
        }
    }
    
    func getStats() -> CacheStats { queue.sync { stats } }
    
    // MARK: - Private Implementation
    
    private func setValue(_ value: Value, forKey key: Key, expirationInterval: TimeInterval?) {
        let interval = expirationInterval ?? configuration.defaultExpirationInterval
        let entry = CacheEntry(value: value, expirationInterval: interval)
        
        // Always set in memory cache
        memoryCache[key] = entry
        
        // Set in disk cache based on policy
        switch configuration.policy {
        case .memoryOnly, .neverCache:
            break
        case .diskOnly, .memoryAndDisk:
            diskCache.set(value, forKey: key, expirationInterval: interval)
        }
        
        // Enforce memory limit
        enforceMemoryLimit()
        updateStats()
    }
    
    private func getValue(forKey key: Key) -> Value? {
        // Check memory cache first
        if let entry = memoryCache[key] {
            if entry.isExpired {
                memoryCache.removeValue(forKey: key)
                stats.memoryMissCount += 1
                return nil
            }
            
            stats.memoryHitCount += 1
            return entry.value
        }
        
        // Check disk cache if policy allows
        switch configuration.policy {
        case .memoryOnly, .neverCache:
            stats.memoryMissCount += 1
            return nil
        case .diskOnly, .memoryAndDisk:
            if let value = diskCache.get(forKey: key) {
                stats.diskHitCount += 1
                
                // Promote to memory cache if policy allows
                if configuration.policy == .memoryAndDisk {
                    let entry = CacheEntry(value: value, expirationInterval: configuration.defaultExpirationInterval)
                    memoryCache[key] = entry
                    enforceMemoryLimit()
                }
                
                return value
            } else {
                stats.diskMissCount += 1
                return nil
            }
        }
    }
    
    private func removeValue(forKey key: Key) {
        memoryCache.removeValue(forKey: key)
        diskCache.remove(forKey: key)
        updateStats()
    }
    
    private func clearExpiredEntries() {
        // Clear expired memory entries
        memoryCache = memoryCache.filter { !$0.value.isExpired }
        
        // Clear expired disk entries
        diskCache.clearExpired()
        
        updateStats()
    }
    
    private func enforceMemoryLimit() {
        while memoryCache.count > configuration.maxMemoryItems {
            // Remove least recently accessed item
            if let oldestKey = memoryCache.min(by: { $0.value.timestamp < $1.value.timestamp })?.key {
                memoryCache.removeValue(forKey: oldestKey)
            }
        }
    }
    
    private func updateStats() {
        stats = CacheStats(
            memoryHitCount: stats.memoryHitCount,
            memoryMissCount: stats.memoryMissCount,
            diskHitCount: stats.diskHitCount,
            diskMissCount: stats.diskMissCount,
            totalMemorySize: memoryCache.count * MemoryLayout<CacheEntry<Value>>.size,
            totalDiskSize: diskCache.getSize(),
            itemCount: memoryCache.count + diskCache.getCount()
        )
    }
    
    private func startCleanupTimer() {
        // Use a GCD timer so it reliably fires on our utility queue
        let timer = DispatchSource.makeTimerSource(queue: queue)
        timer.schedule(deadline: .now() + configuration.cleanupInterval,
                       repeating: configuration.cleanupInterval)
        timer.setEventHandler { [weak self] in
            self?.clearExpired()
        }
        timer.resume()
        cleanupTimer = timer
    }
}

// MARK: - Disk Cache Implementation
class DiskCache<Key: Codable, Value: Codable> {
    private let fileManager = FileManager.default
    private let cacheDirectory: URL
    private let maxSize: Int
    private var currentSize: Int = 0
    
    init(maxSize: Int) {
        self.maxSize = maxSize
        
        // Create cache directory
        let cachesDirectory = fileManager
            .urls(for: .cachesDirectory, in: .userDomainMask)
            .first ?? fileManager.temporaryDirectory
        self.cacheDirectory = cachesDirectory.appendingPathComponent("CheerCenterCache")
        
        try? fileManager.createDirectory(at: cacheDirectory, withIntermediateDirectories: true)
        
        // Calculate current size
        calculateCurrentSize()
    }
    
    func set(_ value: Value, forKey key: Key, expirationInterval: TimeInterval?) {
        let entry = CacheEntry(value: value, expirationInterval: expirationInterval)
        let data = try? JSONEncoder().encode(entry)
        
        guard let data = data else { return }
        
        let fileURL = fileURL(for: key)
        try? data.write(to: fileURL)
        
        currentSize += data.count
        enforceSizeLimit()
    }
    
    func get(forKey key: Key) -> Value? {
        let fileURL = fileURL(for: key)
        
        guard let data = try? Data(contentsOf: fileURL) else { return nil }
        guard let entry = try? JSONDecoder().decode(CacheEntry<Value>.self, from: data) else { return nil }
        
        if entry.isExpired {
            try? fileManager.removeItem(at: fileURL)
            return nil
        }
        
        return entry.value
    }
    
    func remove(forKey key: Key) {
        let fileURL = fileURL(for: key)
        try? fileManager.removeItem(at: fileURL)
    }
    
    func removeAll() {
        try? fileManager.removeItem(at: cacheDirectory)
        try? fileManager.createDirectory(at: cacheDirectory, withIntermediateDirectories: true)
        currentSize = 0
    }
    
    func clearExpired() {
        guard let files = try? fileManager.contentsOfDirectory(at: cacheDirectory, includingPropertiesForKeys: nil) else { return }
        
        for fileURL in files {
            guard let data = try? Data(contentsOf: fileURL) else { continue }
            guard let entry = try? JSONDecoder().decode(CacheEntry<Value>.self, from: data) else { continue }
            
            if entry.isExpired {
                try? fileManager.removeItem(at: fileURL)
            }
        }
        
        calculateCurrentSize()
    }
    
    func getSize() -> Int { currentSize }
    
    func getCount() -> Int { (try? fileManager.contentsOfDirectory(at: cacheDirectory, includingPropertiesForKeys: nil).count) ?? 0 }
    
    private func fileURL(for key: Key) -> URL {
        let keyData = try? JSONEncoder().encode(key)
        let keyString = keyData?.base64EncodedString() ?? String(describing: key)
        return cacheDirectory.appendingPathComponent(keyString)
    }
    
    private func calculateCurrentSize() {
        guard let files = try? fileManager.contentsOfDirectory(at: cacheDirectory, includingPropertiesForKeys: [.fileSizeKey]) else { return }
        
        currentSize = files
            .compactMap { fileURL in
                try? fileURL.resourceValues(forKeys: [.fileSizeKey]).fileSize
            }
            .reduce(0, +)
    }
    
    private func enforceSizeLimit() {
        while currentSize > maxSize {
            // Remove oldest file
            guard let files = try? fileManager.contentsOfDirectory(at: cacheDirectory, includingPropertiesForKeys: [.creationDateKey, .fileSizeKey]) else { break }
            
            let sortedFiles = files.sorted { file1, file2 in
                let date1 = (try? file1.resourceValues(forKeys: [.creationDateKey]).creationDate) ?? Date.distantPast
                let date2 = (try? file2.resourceValues(forKeys: [.creationDateKey]).creationDate) ?? Date.distantPast
                return date1 < date2
            }
            
            if let oldestFile = sortedFiles.first {
                let fileSize = (try? oldestFile.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
                try? fileManager.removeItem(at: oldestFile)
                currentSize -= fileSize
            } else {
                break
            }
        }
    }
}

// MARK: - Cache Manager
class CacheManager: ObservableObject {
    static let shared = CacheManager()
    
    private var caches: [String: Any] = [:]
    private let queue = DispatchQueue(label: "com.cheercenter.cachemanager", qos: .utility)
    
    private init() {}
    
    func getCache<Key: Hashable & Codable, Value: Codable>(
        forType type: String,
        configuration: AdvancedCacheConfiguration = .default
    ) -> AdvancedCache<Key, Value> {
        queue.sync {
            if let cache = caches[type] as? AdvancedCache<Key, Value> {
                return cache
            }
            
            let cache = AdvancedCache<Key, Value>(configuration: configuration)
            caches[type] = cache
            return cache
        }
    }
    
    func clearAllCaches() {
        queue.async { [weak self] in
            self?.caches.values.forEach { cache in
                if let advancedCache = cache as? any AdvancedCacheProtocol {
                    advancedCache.removeAll()
                }
            }
        }
    }
    
    func getGlobalStats() -> [String: CacheStats] {
        queue.sync {
            var stats: [String: CacheStats] = [:]
            for (type, cache) in caches {
                if let advancedCache = cache as? any AdvancedCacheProtocol {
                    stats[type] = advancedCache.getStats()
                }
            }
            return stats
        }
    }
}
