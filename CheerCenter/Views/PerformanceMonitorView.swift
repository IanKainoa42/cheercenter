import SwiftUI
import Foundation

/// Debug view for monitoring gesture performance
struct PerformanceMonitorView: View {
    @StateObject private var performanceMonitor = GesturePerformanceMonitor()
    @State private var isVisible = false
    
    var body: some View {
        VStack {
            if isVisible {
                performanceStatsView
            }
            
            Button("Toggle Performance Monitor") {
                isVisible.toggle()
                if isVisible {
                    performanceMonitor.startMonitoring()
                } else {
                    performanceMonitor.stopMonitoring()
                }
            }
            .buttonStyle(.bordered)
            .padding()
        }
    }
    
    private var performanceStatsView: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Gesture Performance")
                .font(.headline)
                .foregroundColor(.primary)
            
            HStack {
                VStack(alignment: .leading) {
                    Text("Gestures: \(performanceMonitor.gestureCount)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Text("Avg Response: \(String(format: "%.3f", performanceMonitor.averageResponseTime))s")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                VStack(alignment: .trailing) {
                    if performanceMonitor.averageResponseTime > 0.1 {
                        Text("⚠️ Slow")
                            .font(.caption)
                            .foregroundColor(.red)
                    } else if performanceMonitor.averageResponseTime > 0.05 {
                        Text("⚠️ Moderate")
                            .font(.caption)
                            .foregroundColor(.orange)
                    } else {
                        Text("✅ Fast")
                            .font(.caption)
                            .foregroundColor(.green)
                    }
                }
            }
            
            // Performance recommendations
            if performanceMonitor.averageResponseTime > 0.1 {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Recommendations:")
                        .font(.caption2)
                        .fontWeight(.semibold)
                        .foregroundColor(.red)
                    
                    Text("• Move heavy work to background queues")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    
                    Text("• Use debouncing for UI updates")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    
                    Text("• Avoid Core Data operations in gesture handlers")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
                .padding(.top, 4)
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(Color(.systemGray6))
        )
        .padding()
    }
}

/// View modifier to add performance monitoring to any view
struct PerformanceMonitoringModifier: ViewModifier {
    @StateObject private var performanceMonitor = GesturePerformanceMonitor()
    
    func body(content: Content) -> some View {
        content
            .onAppear {
                performanceMonitor.startMonitoring()
            }
            .onDisappear {
                performanceMonitor.stopMonitoring()
            }
    }
}

extension View {
    /// Add performance monitoring to a view
    /// - Returns: View with performance monitoring enabled
    func withPerformanceMonitoring() -> some View {
        modifier(PerformanceMonitoringModifier())
    }
}

/// Debug overlay for gesture performance (only in debug builds)
#if DEBUG
struct GesturePerformanceOverlay: View {
    @StateObject private var performanceMonitor = GesturePerformanceMonitor()
    @State private var isVisible = false
    
    var body: some View {
        VStack {
            Spacer()
            
            if isVisible {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Gesture Performance")
                            .font(.caption)
                            .fontWeight(.semibold)
                        
                        Text("Count: \(performanceMonitor.gestureCount)")
                            .font(.caption2)
                        
                        Text("Avg: \(String(format: "%.3f", performanceMonitor.averageResponseTime))s")
                            .font(.caption2)
                    }
                    .foregroundColor(.white)
                    .padding(8)
                    .background(
                        RoundedRectangle(cornerRadius: 6)
                            .fill(Color.black.opacity(0.7))
                    )
                    
                    Spacer()
                }
                .padding()
            }
        }
        .onAppear {
            performanceMonitor.startMonitoring()
        }
        .onDisappear {
            performanceMonitor.stopMonitoring()
        }
        .onTapGesture(count: 3) {
            // Triple tap to toggle overlay
            isVisible.toggle()
        }
    }
}

extension View {
    /// Add gesture performance overlay (debug only)
    /// - Returns: View with performance overlay
    func withGesturePerformanceOverlay() -> some View {
        self.overlay(
            GesturePerformanceOverlay()
        )
    }
}
#endif