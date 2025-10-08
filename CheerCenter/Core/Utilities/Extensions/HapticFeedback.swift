//
//  HapticFeedback.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/8/25.
//

import SwiftUI

/// Simple haptic feedback utilities for SwiftUI
struct HapticFeedback {
    
    /// Provides light haptic feedback
    static func light() {
        #if os(iOS)
        let impactFeedback = UIImpactFeedbackGenerator(style: .light)
        impactFeedback.impactOccurred()
        #endif
    }
    
    /// Provides medium haptic feedback
    static func medium() {
        #if os(iOS)
        let impactFeedback = UIImpactFeedbackGenerator(style: .medium)
        impactFeedback.impactOccurred()
        #endif
    }
    
    /// Provides heavy haptic feedback
    static func heavy() {
        #if os(iOS)
        let impactFeedback = UIImpactFeedbackGenerator(style: .heavy)
        impactFeedback.impactOccurred()
        #endif
    }
    
    /// Provides success haptic feedback
    static func success() {
        #if os(iOS)
        let notificationFeedback = UINotificationFeedbackGenerator()
        notificationFeedback.notificationOccurred(.success)
        #endif
    }
    
    /// Provides error haptic feedback
    static func error() {
        #if os(iOS)
        let notificationFeedback = UINotificationFeedbackGenerator()
        notificationFeedback.notificationOccurred(.error)
        #endif
    }
    
    /// Provides warning haptic feedback
    static func warning() {
        #if os(iOS)
        let notificationFeedback = UINotificationFeedbackGenerator()
        notificationFeedback.notificationOccurred(.warning)
        #endif
    }
}

/// SwiftUI View extension for haptic feedback
extension View {
    /// Adds haptic feedback to a tap gesture
    /// - Parameters:
    ///   - type: The type of haptic feedback to provide
    ///   - action: The action to perform
    func onTapGestureWithHaptic(_ type: HapticFeedbackType = .light, action: @escaping () -> Void) -> some View {
        self.onTapGesture {
            switch type {
            case .light:
                HapticFeedback.light()
            case .medium:
                HapticFeedback.medium()
            case .heavy:
                HapticFeedback.heavy()
            case .success:
                HapticFeedback.success()
            case .error:
                HapticFeedback.error()
            case .warning:
                HapticFeedback.warning()
            }
            action()
        }
    }
}

/// Haptic feedback types
enum HapticFeedbackType {
    case light
    case medium
    case heavy
    case success
    case error
    case warning
}
