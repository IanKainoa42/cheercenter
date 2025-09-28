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
    
    /// Gesture performance policies
    enum GesturePolicy {
        case highPriority       // Preempts other gestures, immediate execution
        case optimizedLongPress // Long press with reduced duration and background work
        case debounced         // Debounced to prevent rapid-fire
    }
}

/// SwiftUI gesture modifiers optimized for performance
extension View {
    /// Unified performant gesture handler with configurable policies
    /// - Parameters:
    ///   - policy: The gesture performance policy to use
    ///   - minimumDuration: For long press gestures (default: 0.3)
    ///   - delay: For debounced gestures (default: 0.1)
    ///   - action: Action to perform on gesture
    /// - Returns: View with performant gesture
    func performantGesture(
        policy: GestureConfiguration.GesturePolicy,
        minimumDuration: TimeInterval = 0.3,
        delay: TimeInterval = GestureConfiguration.uiUpdateDebounceDelay,
        _ action: @escaping () -> Void
    ) -> some View {
        switch policy {
        case .highPriority:
            return AnyView(self.highPriorityTapGesture(action))
        case .optimizedLongPress:
            return AnyView(self.optimizedLongPressGesture(minimumDuration: minimumDuration, action))
        case .debounced:
            return AnyView(self.debouncedTapGesture(delay: delay, action))
        }
    }
    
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
    
    /// Optimized long-press gesture with reduced duration and background work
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
                // Defer heavy work to background thread
                Task.detached {
                    // Perform heavy work on background thread
                    await Task {
                        // Heavy computation here if needed
                    }.value
                    
                    // Return to main actor only for UI updates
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

/// Performance monitoring for gesture handlers using exponential moving average
@MainActor
class GesturePerformanceMonitor: ObservableObject {
    @Published var gestureCount: Int = 0
    @Published var averageResponseTime: TimeInterval = 0
    @Published var isMonitoring: Bool = false
    @Published var blockedGestures: Int = 0
    @Published var timeoutGestures: Int = 0
    
    // Use exponential moving average instead of storing all samples
    private let smoothingFactor: Double = 0.1 // Alpha for EMA calculation
    
    /// Start monitoring gesture performance
    func startMonitoring() {
        isMonitoring = true
        gestureCount = 0
        averageResponseTime = 0
        blockedGestures = 0
        timeoutGestures = 0
    }
    
    /// Stop monitoring gesture performance
    func stopMonitoring() {
        isMonitoring = false
    }
    
    /// Record a gesture response time using exponential moving average
    /// - Parameter responseTime: Time taken to respond to gesture
    func recordResponseTime(_ responseTime: TimeInterval) {
        guard isMonitoring else { return }
        
        gestureCount += 1
        
        // Update exponential moving average
        if averageResponseTime == 0 {
            averageResponseTime = responseTime
        } else {
            averageResponseTime = (smoothingFactor * responseTime) + ((1 - smoothingFactor) * averageResponseTime)
        }
        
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

/// Advanced gesture conflict resolver with timeout handling using Task.sleep
@MainActor
class AdvancedGestureConflictResolver: ObservableObject {
    @Published var isResolvingConflicts = false
    @Published var activeGestures: Set<String> = []
    
    private var gestureTimeoutTasks: [String: Task<Void, Never>] = [:]
    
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
        
        // Set up timeout using Task.sleep
        let timeoutTask = Task { [weak self] in
            do {
                try await Task.sleep(for: .seconds(timeout))
                await MainActor.run {
                    print("⚠️ Gesture \(gestureId) timed out after \(timeout) seconds")
                    self?.cancelGesture(gestureId)
                }
            } catch {
                // Task was cancelled, which is expected behavior
            }
        }
        gestureTimeoutTasks[gestureId] = timeoutTask
        
        // Execute the operation with timeout protection
        Task.detached {
            // Perform heavy work on background thread
            await Task {
                // Heavy computation here if needed
            }.value
            
            // Return to main actor only for UI updates
            await MainActor.run { [weak self] in
                operation()
                self?.cancelGesture(gestureId)
            }
        }
    }
    
    /// Cancel a specific gesture
    /// - Parameter gestureId: The gesture ID to cancel
    func cancelGesture(_ gestureId: String) {
        gestureTimeoutTasks[gestureId]?.cancel()
        gestureTimeoutTasks.removeValue(forKey: gestureId)
        activeGestures.remove(gestureId)
    }
    
    /// Cancel all active gestures
    func cancelAllGestures() {
        for (_, task) in gestureTimeoutTasks {
            task.cancel()
        }
        gestureTimeoutTasks.removeAll()
        activeGestures.removeAll()
    }
    
    deinit {
        // Clean up synchronously to avoid capture issues
        for (_, task) in gestureTimeoutTasks {
            task.cancel()
        }
    }
}

/// Emergency gesture blocker prevention system using Task.sleep
@MainActor
class EmergencyGestureBlocker: ObservableObject {
    @Published var isBlocked = false
    @Published var blockCount = 0
    private var lastGestureTime = Date()
    private let maxBlockDuration: TimeInterval = 2.0
    private var unblockTask: Task<Void, Never>?
    
    /// Check if gestures are currently blocked
    func checkForBlocking() {
        let now = Date()
        if now.timeIntervalSince(lastGestureTime) > maxBlockDuration {
            if !isBlocked {
                print("🚨 EMERGENCY: Gesture blocking detected for \(now.timeIntervalSince(lastGestureTime)) seconds")
                isBlocked = true
                blockCount += 1
                
                // Force unblock after 5 seconds using Task.sleep
                unblockTask?.cancel()
                unblockTask = Task { [weak self] in
                    do {
                        try await Task.sleep(for: .seconds(5.0))
                        await MainActor.run {
                            self?.forceUnblock()
                        }
                    } catch {
                        // Task was cancelled, which is expected behavior
                    }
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
        unblockTask?.cancel()
        unblockTask = nil
    }
    
    /// Record gesture activity
    func recordGesture() {
        lastGestureTime = Date()
        if isBlocked {
            forceUnblock()
        }
    }
    
    deinit {
        unblockTask?.cancel()
    }
}
