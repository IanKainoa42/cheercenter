import SwiftUI
import Foundation

/// Debug view to monitor performance and identify freezing issues
struct PerformanceDebugView: View {
    @StateObject private var performanceOptimizer = PerformanceOptimizer.shared
    @State private var frameRate: Double = 60.0
    @State private var lastFrameTime: Date = Date()
    @State private var frameCount = 0
    @State private var isMonitoring = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Performance Monitor")
                .font(.headline)
                .foregroundColor(.primary)
            
            HStack {
                Text("Frame Rate:")
                Spacer()
                Text("\(String(format: "%.1f", frameRate)) FPS")
                    .foregroundColor(frameRate < 30 ? .red : frameRate < 50 ? .orange : .green)
            }
            
            HStack {
                Text("Heavy Operations:")
                Spacer()
                if performanceOptimizer.debugIsPerformingHeavyOperation {
                    Text("Running...")
                        .foregroundColor(.orange)
                } else {
                    Text("Idle")
                        .foregroundColor(.green)
                }
            }
            
            if performanceOptimizer.debugLastOperationTime > 0 {
                HStack {
                    Text("Last Operation:")
                    Spacer()
                    Text("\(String(format: "%.3f", performanceOptimizer.debugLastOperationTime))s")
                        .foregroundColor(performanceOptimizer.debugLastOperationTime > 0.1 ? .red : .green)
                }
            }
            
            Button(isMonitoring ? "Stop Monitoring" : "Start Monitoring") {
                isMonitoring.toggle()
                if isMonitoring {
                    startFrameRateMonitoring()
                } else {
                    stopFrameRateMonitoring()
                }
            }
            .buttonStyle(.bordered)
        }
        .padding()
        .background(Color(.systemGroupedBackground))
        .cornerRadius(12)
    }
    
    private func startFrameRateMonitoring() {
        frameCount = 0
        lastFrameTime = Date()
        
        Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in
            let currentTime = Date()
            let timeElapsed = currentTime.timeIntervalSince(lastFrameTime)
            
            if timeElapsed > 0 {
                frameRate = Double(frameCount) / timeElapsed
            }
            
            frameCount = 0
            lastFrameTime = currentTime
        }
    }
    
    private func stopFrameRateMonitoring() {
        // Timer will be invalidated when view disappears
    }
}

/// Performance overlay that can be added to any view for debugging
struct PerformanceOverlay: View {
    @State private var showDebugView = false
    
    var body: some View {
        VStack {
            Spacer()
            HStack {
                Spacer()
                Button(action: { showDebugView.toggle() }) {
                    Image(systemName: "speedometer")
                        .font(.title2)
                        .foregroundColor(.white)
                        .padding(8)
                        .background(Color.blue)
                        .clipShape(Circle())
                }
                .padding(.trailing, 16)
                .padding(.bottom, 16)
            }
        }
        .sheet(isPresented: $showDebugView) {
            NavigationView {
                PerformanceDebugView()
                    .navigationTitle("Performance Monitor")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .navigationBarTrailing) {
                            Button("Done") {
                                showDebugView = false
                            }
                        }
                    }
            }
        }
    }
}

/// Extension to easily add performance monitoring to any view
extension View {
    func withPerformanceMonitoring() -> some View {
        self.overlay(PerformanceOverlay())
    }
}
