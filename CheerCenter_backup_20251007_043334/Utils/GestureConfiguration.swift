//
//  GestureConfiguration.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import Foundation
import SwiftUI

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
    ///   - policy: Gesture performance policy
    ///   - minimumDuration: Minimum duration for long press gestures
    ///   - action: Action to perform on gesture
    /// - Returns: View with performant gesture
    func performantGesture(
        policy: GestureConfiguration.GesturePolicy = .highPriority,
        minimumDuration: TimeInterval = GestureConfiguration.maxLongPressDuration,
        action: @escaping () -> Void
    ) -> some View {
        switch policy {
        case .highPriority:
            return AnyView(self.highPriorityTapGesture(action))
        case .optimizedLongPress:
            return AnyView(self.optimizedLongPressGesture(minimumDuration: minimumDuration, action))
        case .debounced:
            return AnyView(self.debouncedTapGesture(action))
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
                        action()
                    }
            )
    }
    
    /// Optimized long press gesture with background work
    /// - Parameters:
    ///   - minimumDuration: Minimum duration for long press
    ///   - action: Action to perform on long press
    /// - Returns: View with optimized long press gesture
    func optimizedLongPressGesture(
        minimumDuration: TimeInterval = GestureConfiguration.maxLongPressDuration,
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
        self
            .onTapGesture {
                // Use unified debouncer
                Debouncer.shared.debounce(action)
            }
    }
}

/// Gesture conflict resolution utilities
struct GestureConflictResolver {
    /// Resolve conflicts between scroll view and custom gestures
    /// - Parameters:
    ///   - scrollView: The scroll view to configure
    ///   - customGesture: The custom gesture to add
    /// - Returns: Configured scroll view with resolved conflicts
    static func resolveScrollViewConflicts<Content: View>(
        _ scrollView: ScrollView<Content>,
        customGesture: some Gesture
    ) -> some View {
        scrollView
            .simultaneousGesture(customGesture)
    }
    
    /// Create a gesture that can coexist with scrolling
    /// - Parameter action: Action to perform
    /// - Returns: Gesture that works with scrolling
    static func scrollFriendlyTapGesture(_ action: @escaping () -> Void) -> some Gesture {
        TapGesture()
            .onEnded { _ in
                action()
            }
    }
}
