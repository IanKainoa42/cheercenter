import Foundation
import Combine
import UIKit
import SwiftUI

// MARK: - Memory Pressure Levels
enum MemoryPressureLevel {
    case normal
    case warning
    case critical
    
    var threshold: Double {
        switch self {
        case .normal: return 0.7
        case .warning: return 0.85
        case .critical: return 0.95
        }
    }
}

// MARK: - Memory Usage Info
struct MemoryUsageInfo {
    let usedMemory: UInt64
    let totalMemory: UInt64
    let availableMemory: UInt64
    let usagePercentage: Double
    
    var pressureLevel: MemoryPressureLevel {
        switch usagePercentage {
        case 0..<0.7: return .normal
        case 0.7..<0.85: return .warning
        default: return .critical
        }
    }
}

// MARK: - Memory Manager Protocol
protocol MemoryManagerProtocol: AnyObject {
    var currentMemoryUsage: MemoryUsageInfo { get }
    var memoryPressureLevel: MemoryPressureLevel { get }
    var onMemoryWarning: PassthroughSubject<Void, Never> { get }
    var onMemoryCritical: PassthroughSubject<Void, Never> { get }
    
    func startMonitoring()
    func stopMonitoring()
    func requestMemoryCleanup()
    func registerCleanupHandler(_ handler: @escaping () -> Void)
}

// MARK: - Advanced Memory Manager
class AdvancedMemoryManager: MemoryManagerProtocol, ObservableObject {
    static let shared = AdvancedMemoryManager()
    
    // MARK: - Published Properties
    @Published var currentMemoryUsage: MemoryUsageInfo = MemoryUsageInfo(
        usedMemory: 0,
        totalMemory: 0,
        availableMemory: 0,
        usagePercentage: 0
    )
    
    @Published var memoryPressureLevel: MemoryPressureLevel = .normal
    
    // MARK: - Subjects
    let onMemoryWarning = PassthroughSubject<Void, Never>()
    let onMemoryCritical = PassthroughSubject<Void, Never>()
    
    // MARK: - Private Properties
    private var monitoringTimer: Timer?
    private var cleanupHandlers: [() -> Void] = []
    private var lastCleanupTime: Date = Date.distantPast
    private let minimumCleanupInterval: TimeInterval = 30 // 30 seconds
    private let monitoringInterval: TimeInterval = 5 // 5 seconds
    
    private init() {
        setupMemoryWarningObserver()
    }
    
    deinit {
        stopMonitoring()
        NotificationCenter.default.removeObserver(self)
    }
    
    // MARK: - Public Interface
    
    func startMonitoring() {
        guard monitoringTimer == nil else { return }
        
        monitoringTimer = Timer.scheduledTimer(withTimeInterval: monitoringInterval, repeats: true) { [weak self] _ in
            self?.updateMemoryUsage()
        }
        
        // Initial update
        updateMemoryUsage()
    }
    
    func stopMonitoring() {
        monitoringTimer?.invalidate()
        monitoringTimer = nil
    }
    
    func requestMemoryCleanup() {
        let now = Date()
        guard now.timeIntervalSince(lastCleanupTime) >= minimumCleanupInterval else { return }
        
        lastCleanupTime = now
        
        DispatchQueue.global(qos: .utility).async { [weak self] in
            self?.performMemoryCleanup()
        }
    }
    
    func registerCleanupHandler(_ handler: @escaping () -> Void) {
        cleanupHandlers.append(handler)
    }
    
    // MARK: - Private Implementation
    
    private func updateMemoryUsage() {
        let usageInfo = getCurrentMemoryUsage()
        
        DispatchQueue.main.async { [weak self] in
            self?.currentMemoryUsage = usageInfo
            self?.memoryPressureLevel = usageInfo.pressureLevel
            
            // Trigger warnings based on pressure level
            switch usageInfo.pressureLevel {
            case .warning:
                self?.onMemoryWarning.send()
            case .critical:
                self?.onMemoryCritical.send()
                self?.requestMemoryCleanup()
            case .normal:
                break
            }
        }
    }
    
    private func getCurrentMemoryUsage() -> MemoryUsageInfo {
        var info = mach_task_basic_info()
        var count = mach_msg_type_number_t(MemoryLayout<mach_task_basic_info>.size)/4
        
        let kerr: kern_return_t = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: 1) {
                task_info(mach_task_self_,
                         task_flavor_t(MACH_TASK_BASIC_INFO),
                         $0,
                         &count)
            }
        }
        
        if kerr == KERN_SUCCESS {
            let usedMemory = UInt64(info.resident_size)
            let totalMemory = UInt64(ProcessInfo.processInfo.physicalMemory)
            let availableMemory = totalMemory - usedMemory
            let usagePercentage = Double(usedMemory) / Double(totalMemory)
            
            return MemoryUsageInfo(
                usedMemory: usedMemory,
                totalMemory: totalMemory,
                availableMemory: availableMemory,
                usagePercentage: usagePercentage
            )
        } else {
            // Fallback to basic memory info
            let totalMemory = UInt64(ProcessInfo.processInfo.physicalMemory)
            return MemoryUsageInfo(
                usedMemory: 0,
                totalMemory: totalMemory,
                availableMemory: totalMemory,
                usagePercentage: 0
            )
        }
    }
    
    private func performMemoryCleanup() {
        // Execute all registered cleanup handlers
        for handler in cleanupHandlers {
            handler()
        }
        
        // System-level cleanup
        performSystemCleanup()
    }
    
    private func performSystemCleanup() {
        // Clear image cache
        clearImageCache()
        
        // Force garbage collection
        autoreleasepool {
            // This will help release autoreleased objects
        }
        
        // Clear URL cache
        URLCache.shared.removeAllCachedResponses()
        
        // Clear temporary files
        clearTemporaryFiles()
    }
    
    private func clearImageCache() {
        // Clear UIImage cache if available
        if #available(iOS 13.0, *) {
            // UIImage has internal caching that we can't directly clear,
            // but we can trigger memory pressure
        }
    }
    
    private func clearTemporaryFiles() {
        let tempDirectory = FileManager.default.temporaryDirectory
        try? FileManager.default.contentsOfDirectory(at: tempDirectory, includingPropertiesForKeys: nil)
            .forEach { url in
                try? FileManager.default.removeItem(at: url)
            }
    }
    
    private func setupMemoryWarningObserver() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(didReceiveMemoryWarning),
            name: UIApplication.didReceiveMemoryWarningNotification,
            object: nil
        )
    }
    
    @objc private func didReceiveMemoryWarning() {
        DispatchQueue.main.async { [weak self] in
            self?.onMemoryWarning.send()
            self?.requestMemoryCleanup()
        }
    }
}

// MARK: - Memory Optimized Collections
class MemoryOptimizedArray<T> {
    private var storage: [T] = []
    private let maxCapacity: Int
    private let evictionPolicy: EvictionPolicy
    
    enum EvictionPolicy {
        case fifo // First In, First Out
        case lru  // Least Recently Used
        case lfu  // Least Frequently Used
    }
    
    init(maxCapacity: Int = 1000, evictionPolicy: EvictionPolicy = .lru) {
        self.maxCapacity = maxCapacity
        self.evictionPolicy = evictionPolicy
    }
    
    func append(_ element: T) {
        if storage.count >= maxCapacity {
            evictElement()
        }
        storage.append(element)
    }
    
    func removeAll() {
        storage.removeAll()
    }
    
    var count: Int {
        return storage.count
    }
    
    subscript(index: Int) -> T {
        return storage[index]
    }
    
    private func evictElement() {
        switch evictionPolicy {
        case .fifo:
            storage.removeFirst()
        case .lru, .lfu:
            // For simplicity, remove first element
            // In a real implementation, you'd track access patterns
            storage.removeFirst()
        }
    }
}

// MARK: - Memory Efficient String Storage
class MemoryEfficientStringStorage {
    private var strings: [String: Int] = [:]
    private var reverseLookup: [Int: String] = [:]
    private var nextId: Int = 0
    
    func store(_ string: String) -> Int {
        if let id = strings[string] {
            return id
        }
        
        let id = nextId
        nextId += 1
        
        strings[string] = id
        reverseLookup[id] = string
        
        return id
    }
    
    func retrieve(_ id: Int) -> String? {
        return reverseLookup[id]
    }
    
    func remove(_ string: String) {
        if let id = strings[string] {
            strings.removeValue(forKey: string)
            reverseLookup.removeValue(forKey: id)
        }
    }
    
    var count: Int {
        return strings.count
    }
}

// MARK: - Memory Usage Extensions
extension MemoryUsageInfo {
    var formattedUsedMemory: String {
        return ByteCountFormatter.string(fromByteCount: Int64(usedMemory), countStyle: .memory)
    }
    
    var formattedTotalMemory: String {
        return ByteCountFormatter.string(fromByteCount: Int64(totalMemory), countStyle: .memory)
    }
    
    var formattedAvailableMemory: String {
        return ByteCountFormatter.string(fromByteCount: Int64(availableMemory), countStyle: .memory)
    }
}

// MARK: - View Modifier for Memory Monitoring
struct MemoryMonitoringModifier: ViewModifier {
    @StateObject private var memoryManager = AdvancedMemoryManager.shared
    let onMemoryWarning: (() -> Void)?
    let onMemoryCritical: (() -> Void)?
    
    init(onMemoryWarning: (() -> Void)? = nil, onMemoryCritical: (() -> Void)? = nil) {
        self.onMemoryWarning = onMemoryWarning
        self.onMemoryCritical = onMemoryCritical
    }
    
    func body(content: Content) -> some View {
        content
            .onAppear {
                memoryManager.startMonitoring()
            }
            .onDisappear {
                memoryManager.stopMonitoring()
            }
            .onReceive(memoryManager.onMemoryWarning) {
                onMemoryWarning?()
            }
            .onReceive(memoryManager.onMemoryCritical) {
                onMemoryCritical?()
            }
    }
}

extension View {
    func memoryMonitoring(
        onMemoryWarning: (() -> Void)? = nil,
        onMemoryCritical: (() -> Void)? = nil
    ) -> some View {
        modifier(MemoryMonitoringModifier(
            onMemoryWarning: onMemoryWarning,
            onMemoryCritical: onMemoryCritical
        ))
    }
}
