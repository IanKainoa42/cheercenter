import Foundation
import SwiftUI
import Combine

/// Emergency gesture monitoring and response system
@MainActor
class GestureEmergencySystem: ObservableObject {
    @Published var isEmergencyMode = false
    @Published var blockedGestures = 0
    @Published var lastGestureTime = Date()
    @Published var emergencyCount = 0
    
    nonisolated(unsafe) private var monitoringTimer: Timer?
    nonisolated(unsafe) private var emergencyTimer: Timer?
    private let maxBlockDuration: TimeInterval = 3.0
    private let emergencyCheckInterval: TimeInterval = 2.0
    
    init() {
        // Disabled monitoring to prevent performance issues
        // startMonitoring()
    }
    
    deinit {
        stopMonitoring()
    }
    
    /// Start monitoring for gesture blocking (DISABLED)
    func startMonitoring() {
        // Disabled to prevent performance issues
        // let timer = Timer.scheduledTimer(withTimeInterval: emergencyCheckInterval, repeats: true) { [weak self] _ in
        //     Task { @MainActor in
        //         self?.checkForBlocking()
        //     }
        // }
        // RunLoop.main.add(timer, forMode: .common)
        // monitoringTimer = timer
    }
    
    /// Stop monitoring
    nonisolated func stopMonitoring() {
        monitoringTimer?.invalidate()
        monitoringTimer = nil
        emergencyTimer?.invalidate()
        emergencyTimer = nil
    }
    
    /// Check for gesture blocking
    private func checkForBlocking() {
        let now = Date()
        let timeSinceLastGesture = now.timeIntervalSince(lastGestureTime)
        
        if timeSinceLastGesture > maxBlockDuration {
            if !isEmergencyMode {
                print("🚨 EMERGENCY: Gesture blocking detected for \(timeSinceLastGesture) seconds")
                isEmergencyMode = true
                blockedGestures += 1
                emergencyCount += 1
                
                // Trigger emergency response
                triggerEmergencyResponse()
            }
        } else {
            if isEmergencyMode {
                print("✅ Gesture blocking resolved")
                isEmergencyMode = false
            }
        }
    }
    
    /// Trigger emergency response
    private func triggerEmergencyResponse() {
        print("🚨 Triggering emergency gesture response")
        
        // Force unblock after 2 seconds
        let timer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: false) { [weak self] _ in
            Task { @MainActor in
                self?.forceUnblock()
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        emergencyTimer = timer
    }
    
    /// Force unblock gestures
    func forceUnblock() {
        print("🔓 Force unblocking all gestures")
        isEmergencyMode = false
        lastGestureTime = Date()
        
        // Cancel emergency timer
        emergencyTimer?.invalidate()
        emergencyTimer = nil
    }
    
    /// Record gesture activity
    func recordGesture() {
        lastGestureTime = Date()
        if isEmergencyMode {
            forceUnblock()
        }
    }
    
    /// Get emergency status
    var emergencyStatus: String {
        if isEmergencyMode {
            return "🚨 BLOCKED"
        } else {
            return "✅ OK"
        }
    }
}

/// Emergency gesture view modifier (DISABLED)
struct EmergencyGestureModifier: ViewModifier {
    let action: () -> Void
    
    func body(content: Content) -> some View {
        content
            .onTapGesture {
                action()
            }
    }
}

/// Extension to add emergency gesture handling
extension View {
    /// Add emergency gesture handling with monitoring
    /// - Parameter action: The action to perform on tap
    /// - Returns: View with emergency gesture handling
    func emergencyGestureHandling(_ action: @escaping () -> Void) -> some View {
        self.modifier(EmergencyGestureModifier(action: action))
    }
}

