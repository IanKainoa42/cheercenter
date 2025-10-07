//
//  Debouncer.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import Foundation
import SwiftUI

/// Unified debouncing utility for preventing rapid-fire operations
class Debouncer: ObservableObject {
    static let shared = Debouncer()
    
    private var workItem: DispatchWorkItem?
    private var timer: Timer?
    let delay: TimeInterval
    private var lastExecutionTime: Date = Date.distantPast
    private let minimumInterval: TimeInterval
    
    /// Initialize debouncer with specified delay and optional minimum interval
    /// - Parameters:
    ///   - delay: Delay before executing the operation
    ///   - minimumInterval: Minimum time between executions (default: 50ms)
    init(delay: TimeInterval = 0.1, minimumInterval: TimeInterval = 0.05) {
        self.delay = delay
        self.minimumInterval = minimumInterval
    }
    
    /// Debounce an operation using DispatchQueue (preferred for most cases)
    /// - Parameter operation: The operation to debounce
    func debounce(_ operation: @escaping () -> Void) {
        // Prevent rapid-fire executions
        let now = Date()
        if now.timeIntervalSince(lastExecutionTime) < minimumInterval {
            return
        }
        
        // Cancel any existing work item
        workItem?.cancel()
        
        // Create new work item with weak self to prevent retain cycles
        workItem = DispatchWorkItem { [weak self] in
            self?.lastExecutionTime = Date()
            operation()
        }
        
        // Schedule the work item with delay
        if let workItem = workItem {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: workItem)
        }
    }
    
    
    /// Cancel any pending debounced operations
    func cancel() {
        workItem?.cancel()
        workItem = nil
        timer?.invalidate()
        timer = nil
    }
    
    /// Execute immediately without debouncing (for critical operations)
    /// - Parameter operation: The operation to execute immediately
    func executeImmediately(_ operation: @escaping () -> Void) {
        cancel()
        lastExecutionTime = Date()
        operation()
    }
    
    /// Check if there are pending operations
    var hasPendingOperation: Bool { workItem != nil || timer != nil }
    
    deinit {
        workItem?.cancel()
        timer?.invalidate()
    }
}

// Note: debouncedTapGesture extension already exists in GestureConfiguration.swift
