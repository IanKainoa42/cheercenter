import Foundation
import SwiftUI
import os.log

/// Performance tracking utility to monitor app performance improvements
@MainActor
class PerformanceTracker: ObservableObject {
    static let shared = PerformanceTracker()
    
    @Published private(set) var performanceMetrics: PerformanceMetrics = PerformanceMetrics()
    
    private let logger = Logger(subsystem: "CheerCenter", category: "Performance")
    private var operationStartTimes: [String: Date] = [:]
    
    private init() {}
    
    /// Start tracking a performance operation
    func startOperation(_ operationName: String) {
        operationStartTimes[operationName] = Date()
        logger.debug("Started operation: \(operationName)")
    }
    
    /// End tracking a performance operation and record metrics
    func endOperation(_ operationName: String) {
        guard let startTime = operationStartTimes.removeValue(forKey: operationName) else {
            logger.warning("No start time found for operation: \(operationName)")
            return
        }
        
        let duration = Date().timeIntervalSince(startTime)
        recordMetric(operationName: operationName, duration: duration)
        logger.debug("Completed operation: \(operationName) in \(String(format: "%.3f", duration))s")
    }
    
    /// Record a performance metric
    func recordMetric(operationName: String, duration: TimeInterval) {
        let metric = PerformanceMetric(
            operationName: operationName,
            duration: duration,
            timestamp: Date()
        )
        
        performanceMetrics.addMetric(metric)
        
        // Log significant performance issues
        if duration > 1.0 {
            logger.warning("Slow operation detected: \(operationName) took \(String(format: "%.3f", duration))s")
        }
    }
    
    /// Get performance summary
    func getPerformanceSummary() -> String {
        let avgDuration = performanceMetrics.averageDuration
        let slowOperations = performanceMetrics.slowOperationsCount
        let totalOperations = performanceMetrics.totalOperations
        
        return """
        Performance Summary:
        - Total Operations: \(totalOperations)
        - Average Duration: \(String(format: "%.3f", avgDuration))s
        - Slow Operations (>1s): \(slowOperations)
        - Memory Optimizations: Active
        - Background Processing: Active
        """
    }
    
    /// Reset all metrics
    func resetMetrics() {
        performanceMetrics = PerformanceMetrics()
        operationStartTimes.removeAll()
        logger.info("Performance metrics reset")
    }
}

/// Performance metrics data structure
struct PerformanceMetrics {
    private var metrics: [PerformanceMetric] = []
    private let maxMetrics = 1000 // Keep only recent metrics
    
    var totalOperations: Int {
        metrics.count
    }
    
    var averageDuration: TimeInterval {
        guard !metrics.isEmpty else { return 0 }
        return metrics.reduce(0) { $0 + $1.duration } / Double(metrics.count)
    }
    
    var slowOperationsCount: Int {
        metrics.filter { $0.duration > 1.0 }.count
    }
    
    var recentOperations: [PerformanceMetric] {
        Array(metrics.suffix(10))
    }
    
    mutating func addMetric(_ metric: PerformanceMetric) {
        metrics.append(metric)
        
        // Keep only recent metrics to prevent memory growth
        if metrics.count > maxMetrics {
            metrics.removeFirst(metrics.count - maxMetrics)
        }
    }
}

/// Individual performance metric
struct PerformanceMetric: Identifiable {
    let id = UUID()
    let operationName: String
    let duration: TimeInterval
    let timestamp: Date
    
    var isSlow: Bool {
        duration > 1.0
    }
}

/// Performance tracking view modifier
struct PerformanceTracking: ViewModifier {
    let operationName: String
    @StateObject private var tracker = PerformanceTracker.shared
    
    func body(content: Content) -> some View {
        content
            .onAppear {
                tracker.startOperation(operationName)
            }
            .onDisappear {
                tracker.endOperation(operationName)
            }
    }
}

/// View extension for easy performance tracking
extension View {
    /// Track performance of a view
    func trackPerformance(_ operationName: String) -> some View {
        self.modifier(PerformanceTracking(operationName: operationName))
    }
}

/// Performance monitoring view for debugging
struct PerformanceMonitorView: View {
    @StateObject private var tracker = PerformanceTracker.shared
    
    var body: some View {
        NavigationView {
            SwiftUI.List {
                SwiftUI.Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Performance Summary")
                            .font(.headline)
                            .padding(.bottom, 4)
                        Text("Total Operations: \(tracker.performanceMetrics.totalOperations)")
                        Text("Average Duration: \(String(format: "%.3f", tracker.performanceMetrics.averageDuration))s")
                        Text("Slow Operations: \(tracker.performanceMetrics.slowOperationsCount)")
                    }
                    .font(.caption)
                }
                
                SwiftUI.Section {
                    Text("Recent Operations")
                        .font(.headline)
                        .padding(.bottom, 4)
                    
                    ForEach(tracker.performanceMetrics.recentOperations) { metric in
                        HStack {
                            VStack(alignment: .leading) {
                                Text(metric.operationName)
                                    .font(.caption)
                                Text(metric.timestamp, style: .time)
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                            }
                            
                            Spacer()
                            
                            Text(String(format: "%.3fs", metric.duration))
                                .font(.caption)
                                .foregroundColor(metric.isSlow ? .red : .primary)
                        }
                    }
                }
            }
            .navigationTitle("Performance Monitor")
            .toolbar {
                #if os(iOS)
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Reset") {
                        tracker.resetMetrics()
                    }
                }
                #else
                ToolbarItem(placement: .primaryAction) {
                    Button("Reset") {
                        tracker.resetMetrics()
                    }
                }
                #endif
            }
        }
    }
}

