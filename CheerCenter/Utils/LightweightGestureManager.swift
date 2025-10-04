//
//  LightweightGestureManager.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import CoreData
import Foundation
import SwiftUI

/// Lightweight gesture manager for high-performance gesture handling
@MainActor
class LightweightGestureManager: ObservableObject {
    @Published var isProcessing = false
    private var lastGestureTime: Date = Date.distantPast
    private let minimumInterval = 0.1 // 100ms minimum between gestures
    
    /// Execute a gesture operation with lightweight processing
    /// - Parameters:
    ///   - operation: The operation to execute
    ///   - requiresProcessing: Whether this operation requires processing state
    func executeGesture<T>(_ operation: () -> T, requiresProcessing: Bool = false) -> T {
        // Prevent rapid-fire gestures
        let now = Date()
        if now.timeIntervalSince(lastGestureTime) < minimumInterval {
            return operation()
        }
        
        lastGestureTime = now
        
        if requiresProcessing {
            isProcessing = true
        }
        
        let result = operation()
        
        if requiresProcessing {
            // Reset processing state after a short delay
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                self.isProcessing = false
            }
        }
        
        return result
    }
    
    /// Execute a Core Data operation with immediate processing
    /// - Parameters:
    ///   - operation: The Core Data operation to execute
    ///   - context: The managed object context
    func executeCoreDataOperation<T>(_ operation: (NSManagedObjectContext) -> T, context: NSManagedObjectContext) -> T {
        executeGesture({
            do {
                let result = operation(context)
                try context.save()
                return result
            } catch {
                print("❌ Core Data operation failed: \(error)")
                return operation(context) // Return result even if save fails
            }
        }, requiresProcessing: true)
    }
}

/// View modifier for lightweight gesture handling
struct LightweightGestureModifier: ViewModifier {
    @StateObject private var gestureManager = LightweightGestureManager()
    let operation: () -> Void
    
    func body(content: Content) -> some View {
        content
            .onTapGesture {
                gestureManager.executeGesture(operation)
            }
    }
}

/// Extension to add lightweight gesture handling to any view
extension View {
    /// Add lightweight gesture handling
    /// - Parameter operation: The operation to execute on tap
    /// - Returns: View with lightweight gesture handling
    func lightweightTapGesture(_ operation: @escaping () -> Void) -> some View {
        self.modifier(LightweightGestureModifier(operation: operation))
    }
}
