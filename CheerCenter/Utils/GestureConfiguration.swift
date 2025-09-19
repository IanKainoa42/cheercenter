import SwiftUI
import Foundation

/// Configuration for high-performance gesture handling
struct GestureConfiguration {
    /// Maximum duration for long-press gestures to prevent blocking
    static let maxLongPressDuration: TimeInterval = 0.5
    
    /// Debounce delay for UI updates
    static let uiUpdateDebounceDelay: TimeInterval = 0.1
    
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
    
    private var responseTimes: [TimeInterval] = []
    private let maxSamples = 100
    
    /// Start monitoring gesture performance
    func startMonitoring() {
        isMonitoring = true
        gestureCount = 0
        responseTimes.removeAll()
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
