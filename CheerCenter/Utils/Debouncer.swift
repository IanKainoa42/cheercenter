import Foundation
import SwiftUI

/// Unified debouncing utility for preventing rapid-fire operations
@MainActor
class Debouncer: ObservableObject {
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
    
    /// Debounce an operation using Timer (for compatibility with existing Timer-based code)
    /// - Parameter operation: The operation to debounce
    func debounceWithTimer(_ operation: @escaping () -> Void) {
        // Cancel any existing timer
        timer?.invalidate()
        
        // Create new timer
        timer = Timer.scheduledTimer(withTimeInterval: delay, repeats: false) { [weak self] _ in
            Task { @MainActor in
                self?.lastExecutionTime = Date()
                operation()
            }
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
    var hasPendingOperation: Bool {
        return workItem != nil || timer != nil
    }
    
    deinit {
        workItem?.cancel()
        timer?.invalidate()
    }
}

/// View modifier for debouncing gesture operations
struct DebouncedGestureModifier: ViewModifier {
    @StateObject private var debouncer: Debouncer
    let operation: () -> Void
    
    init(delay: TimeInterval = 0.1, operation: @escaping () -> Void) {
        self._debouncer = StateObject(wrappedValue: Debouncer(delay: delay))
        self.operation = operation
    }
    
    func body(content: Content) -> some View {
        content
            .onTapGesture {
                debouncer.debounce(operation)
            }
    }
}

// Note: debouncedTapGesture extension already exists in GestureConfiguration.swift
