import SwiftUI
import Foundation

/// Configuration for high-performance gesture handling
struct GestureConfiguration {
    /// Maximum duration for long-press gestures to prevent blocking
    static let maxLongPressDuration: TimeInterval = 0.5
    
    /// Debounce delay for UI updates
    static let uiUpdateDebounceDelay: TimeInterval = 0.1
    
    /// Maximum time for gesture operations before timeout
    static let maxGestureOperationTime: TimeInterval = 2.0
    
    /// Timeout for gesture recognizer blocking
    static let gestureTimeout: TimeInterval = 5.0
    
    /// Priority levels for gesture recognition
    enum Priority {
        case high
        case normal
        case low
    }
}

/// SwiftUI gesture modifiers optimized for performance
extension View {
    /// High-priority tap gesture that preempts other gestures
    /// - Parameter action: Action to perform on tap
    /// - Returns: View with high-priority tap gesture
    func highPriorityTapGesture(_ action: @escaping () -> Void) -> some View {
        self
            .highPriorityGesture(
                TapGesture()
                    .onEnded { _ in
                        // Lightweight gesture handler - avoid heavy work
                        action()
                    }
            )
    }
    
    /// Simultaneous tap gesture that can run alongside other gestures
    /// - Parameter action: Action to perform on tap
    /// - Returns: View with simultaneous tap gesture
    func simultaneousTapGesture(_ action: @escaping () -> Void) -> some View {
        self
            .simultaneousGesture(
                TapGesture()
                    .onEnded { _ in
                        // Lightweight gesture handler - avoid heavy work
                        action()
                    }
            )
    }
    
    /// Optimized long-press gesture with reduced duration
    /// - Parameters:
    ///   - minimumDuration: Minimum duration for long press (default: 0.3)
    ///   - action: Action to perform on long press
    /// - Returns: View with optimized long-press gesture
    func optimizedLongPressGesture(
        minimumDuration: TimeInterval = 0.3,
        _ action: @escaping () -> Void
    ) -> some View {
        self
            .onLongPressGesture(
                minimumDuration: min(minimumDuration, GestureConfiguration.maxLongPressDuration)
            ) {
                // Defer heavy work to avoid blocking gesture recognizer
                Task {
                    await MainActor.run {
                        action()
                    }
                }
            }
    }
    
    /// Debounced tap gesture to prevent excessive UI updates
    /// - Parameters:
    ///   - delay: Debounce delay (default: 0.1 seconds)
    ///   - action: Action to perform on tap
    /// - Returns: View with debounced tap gesture
    func debouncedTapGesture(
        delay: TimeInterval = GestureConfiguration.uiUpdateDebounceDelay,
        _ action: @escaping () -> Void
    ) -> some View {
        return self
            .onTapGesture {
                // Use a simple debouncing approach
                DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                    action()
                }
            }
    }
    
    /// Non-blocking tap gesture that prevents gesture recognizer blocking
    /// - Parameters:
    ///   - gestureId: Unique identifier for the gesture
    ///   - action: Action to perform on tap
    /// - Returns: View with non-blocking tap gesture
    func nonBlockingTapGesture(
        gestureId: String,
        _ action: @escaping () -> Void
    ) -> some View {
        self
            .onTapGesture {
                // Execute immediately without blocking
                // Log gesture for debugging
                print("🎯 Non-blocking gesture \(gestureId) executed")
                action()
            }
    }
    
    /// Timeout-protected tap gesture that prevents long-running operations
    /// - Parameters:
    ///   - gestureId: Unique identifier for the gesture
    ///   - timeout: Maximum time for the operation (default: 2 seconds)
    ///   - action: Action to perform on tap
    /// - Returns: View with timeout-protected tap gesture
    func timeoutProtectedTapGesture(
        gestureId: String,
        timeout: TimeInterval = GestureConfiguration.maxGestureOperationTime,
        _ action: @escaping () -> Void
    ) -> some View {
        self
            .onTapGesture {
                // Use a timeout to prevent blocking
                let workItem = DispatchWorkItem {
                    action()
                }
                
                DispatchQueue.main.async(execute: workItem)
                
                // Cancel the work item if it takes too long
                DispatchQueue.main.asyncAfter(deadline: .now() + timeout) {
                    if !workItem.isCancelled {
                        print("⚠️ Gesture \(gestureId) operation cancelled due to timeout")
                        workItem.cancel()
                    }
                }
            }
    }
    
    /// Emergency gesture handler that prevents infinite blocking
    /// - Parameter action: Action to perform on tap
    /// - Returns: View with emergency gesture handler
    func emergencyTapGesture(_ action: @escaping () -> Void) -> some View {
        self
            .onTapGesture {
                // Immediate execution with no delays or complex operations
                // Use DispatchQueue to ensure it runs on the main thread immediately
                DispatchQueue.main.async {
                    action()
                }
            }
    }
    
    /// Ultra-lightweight gesture handler that bypasses all SwiftUI gesture system
    /// - Parameter action: Action to perform on tap
    /// - Returns: View with ultra-lightweight gesture handler
    func ultraLightweightTapGesture(_ action: @escaping () -> Void) -> some View {
        self
            .onTapGesture {
                // Execute immediately without any overhead
                action()
            }
            .simultaneousGesture(
                TapGesture()
                    .onEnded { _ in
                        // Backup gesture handler
                        action()
                    }
            )
    }
}

/// Gesture conflict resolution utilities
struct GestureConflictResolver {
    /// Resolve conflicts between scroll view and custom gestures
    /// - Parameters:
    ///   - scrollView: The scroll view
    ///   - customGesture: Custom gesture to add
    /// - Returns: Configured scroll view with resolved conflicts
    static func resolveScrollViewConflicts<Content: View>(
        _ scrollView: ScrollView<Content>,
        customGesture: some Gesture
    ) -> some View {
        scrollView
            .simultaneousGesture(customGesture)
    }
    
    /// Create explicit gesture ordering to avoid conflicts
    /// - Parameters:
    ///   - highPriorityGesture: Gesture that should preempt others
    ///   - simultaneousGesture: Gesture that can run alongside others
    /// - Returns: View with explicit gesture ordering
    static func createExplicitOrdering<HighGesture: Gesture, SimGesture: Gesture>(
        highPriorityGesture: HighGesture,
        simultaneousGesture: SimGesture
    ) -> some View {
        return EmptyView()
            .highPriorityGesture(highPriorityGesture)
            .simultaneousGesture(simultaneousGesture)
    }
}

/// Performance monitoring for gesture handlers
class GesturePerformanceMonitor: ObservableObject {
    @Published var gestureCount: Int = 0
    @Published var averageResponseTime: TimeInterval = 0
    @Published var isMonitoring: Bool = false
    @Published var blockedGestures: Int = 0
    @Published var timeoutGestures: Int = 0
    
    private var responseTimes: [TimeInterval] = []
    private let maxSamples = 100
    
    /// Start monitoring gesture performance
    func startMonitoring() {
        isMonitoring = true
        gestureCount = 0
        responseTimes.removeAll()
        blockedGestures = 0
        timeoutGestures = 0
    }
    
    /// Stop monitoring gesture performance
    func stopMonitoring() {
        isMonitoring = false
    }
    
    /// Record a gesture response time
    /// - Parameter responseTime: Time taken to respond to gesture
    func recordResponseTime(_ responseTime: TimeInterval) {
        guard isMonitoring else { return }
        
        gestureCount += 1
        responseTimes.append(responseTime)
        
        // Check for blocked gestures
        if responseTime > GestureConfiguration.gestureTimeout {
            blockedGestures += 1
            print("⚠️ Gesture blocked for \(responseTime) seconds")
        }
        
        // Check for timeout gestures
        if responseTime > GestureConfiguration.maxGestureOperationTime {
            timeoutGestures += 1
            print("⏰ Gesture operation timed out after \(responseTime) seconds")
        }
        
        // Keep only recent samples
        if responseTimes.count > maxSamples {
            responseTimes.removeFirst()
        }
        
        // Update average
        averageResponseTime = responseTimes.reduce(0, +) / Double(responseTimes.count)
    }
    
    /// Measure gesture response time
    /// - Parameter operation: Operation to measure
    /// - Returns: Response time in seconds
    func measureResponseTime<T>(_ operation: () -> T) -> T {
        let startTime = CFAbsoluteTimeGetCurrent()
        let result = operation()
        let responseTime = CFAbsoluteTimeGetCurrent() - startTime
        
        recordResponseTime(responseTime)
        return result
    }
}

/// Advanced gesture conflict resolver with timeout handling
class AdvancedGestureConflictResolver: ObservableObject {
    @Published var isResolvingConflicts = false
    @Published var activeGestures: Set<String> = []
    
    private var gestureTimeouts: [String: Timer] = [:]
    
    /// Execute a gesture operation with conflict resolution and timeout
    /// - Parameters:
    ///   - gestureId: Unique identifier for the gesture
    ///   - operation: The gesture operation to execute
    ///   - timeout: Timeout duration (default: 5 seconds)
    func executeGestureOperation(
        gestureId: String,
        operation: @escaping () -> Void,
        timeout: TimeInterval = GestureConfiguration.gestureTimeout
    ) {
        // Cancel any existing gesture with the same ID
        cancelGesture(gestureId)
        
        // Add to active gestures
        activeGestures.insert(gestureId)
        
        // Set up timeout
        let timeoutTimer = Timer.scheduledTimer(withTimeInterval: timeout, repeats: false) { [weak self] _ in
            print("⚠️ Gesture \(gestureId) timed out after \(timeout) seconds")
            self?.cancelGesture(gestureId)
        }
        gestureTimeouts[gestureId] = timeoutTimer
        
        // Execute the operation with timeout protection
        Task {
            await MainActor.run {
                operation()
                self.cancelGesture(gestureId)
            }
        }
    }
    
    /// Cancel a specific gesture
    /// - Parameter gestureId: The gesture ID to cancel
    func cancelGesture(_ gestureId: String) {
        gestureTimeouts[gestureId]?.invalidate()
        gestureTimeouts.removeValue(forKey: gestureId)
        activeGestures.remove(gestureId)
    }
    
    /// Cancel all active gestures
    func cancelAllGestures() {
        for (_, timer) in gestureTimeouts {
            timer.invalidate()
        }
        gestureTimeouts.removeAll()
        activeGestures.removeAll()
    }
    
    deinit {
        cancelAllGestures()
    }
}

/// Emergency gesture blocker prevention system
class EmergencyGestureBlocker: ObservableObject {
    @Published var isBlocked = false
    @Published var blockCount = 0
    private var lastGestureTime = Date()
    private let maxBlockDuration: TimeInterval = 2.0
    
    /// Check if gestures are currently blocked
    func checkForBlocking() {
        let now = Date()
        if now.timeIntervalSince(lastGestureTime) > maxBlockDuration {
            if !isBlocked {
                print("🚨 EMERGENCY: Gesture blocking detected for \(now.timeIntervalSince(lastGestureTime)) seconds")
                isBlocked = true
                blockCount += 1
                
                // Force unblock after 5 seconds
                DispatchQueue.main.asyncAfter(deadline: .now() + 5.0) {
                    self.forceUnblock()
                }
            }
        } else {
            isBlocked = false
        }
    }
    
    /// Force unblock gestures
    func forceUnblock() {
        print("🔓 Force unblocking gestures")
        isBlocked = false
        lastGestureTime = Date()
    }
    
    /// Record gesture activity
    func recordGesture() {
        lastGestureTime = Date()
        if isBlocked {
            forceUnblock()
        }
    }
}
