import SwiftUI
import UIKit

// MARK: - Navigation Bar Constraint Fix
//
// NOTE: This file provides constraint fixes for navigation bar buttons, but is currently
// DISABLED in the app (see CheerCenterApp.swift line 62-63) due to freeze issues during launch.
//
// The constraint fix code is kept for potential future use when the freeze issue is resolved.
// If constraint warnings reappear, this code can be re-enabled after investigating the root cause.
//
// Status: DISABLED - Temporarily removed to avoid launch stalls
// See: CheerCenterApp.swift for usage location and context
//

extension View {
    /// Fixes Auto Layout constraint violations in navigation bar buttons
    /// by ensuring proper sizing and avoiding conflicting constraints
    /// 
    /// Simplified version that targets the specific constraint conflict:
    /// - ItemWrapperView with zero width conflicting with button content constraints
    /// 
    /// This lightweight version only fixes constraints when the view appears,
    /// avoiding launch freeze issues from global fixes.
    func fixNavigationBarConstraints() -> some View {
        self
            .onAppear {
                // Apply fix after a short delay to ensure views are laid out
                Task { @MainActor in
                    try? await Task.sleep(nanoseconds: 50_000_000) // 0.05 seconds
                    fixNavigationBarConstraintsLightweight()
                }
            }
    }
    
    /// Lightweight constraint fix that targets the specific zero-width ItemWrapperView issue
    /// 
    /// This version is optimized to avoid launch freezes by:
    /// 1. Only fixing constraints when views are actually laid out
    /// 2. Using a targeted approach that doesn't recursively scan the entire view hierarchy
    /// 3. Focusing specifically on navigation bar button wrapper views
    private func fixNavigationBarConstraintsLightweight() {
        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let window = windowScene.windows.first else {
            return
        }
        
        // Find navigation bars specifically to avoid scanning entire hierarchy
        func findNavigationBars(in view: UIView, result: inout [UIView]) {
            // Check if this is a navigation bar or contains navigation bar components
            let className = String(describing: type(of: view))
            
            if className.contains("UINavigationBar") || className.contains("NavigationButtonBar") {
                result.append(view)
            }
            
            // Only recurse into subviews if we haven't found navigation bars yet
            // This limits the search scope
            if result.isEmpty || className.contains("Navigation") {
                for subview in view.subviews {
                    findNavigationBars(in: subview, result: &result)
                }
            }
        }
        
        var navigationBars: [UIView] = []
        findNavigationBars(in: window, result: &navigationBars)
        
        // Fix constraints only in navigation bar areas
        func fixConstraints(in view: UIView) {
            let className = String(describing: type(of: view))
            
            // Target ItemWrapperView with zero-width constraint
            // The NSAutoresizingMaskLayoutConstraint creates width == 0, which conflicts with button content
            if className.contains("ItemWrapperView") {
                // Disable autoresizing mask to prevent zero-width constraint
                view.translatesAutoresizingMaskIntoConstraints = false
                
                // Find and remove zero-width constraints from self and superview
                let zeroWidthConstraints = view.constraints.filter { constraint in
                    constraint.firstAttribute == .width && constraint.constant == 0
                }
                
                var superviewZeroWidthConstraints: [NSLayoutConstraint] = []
                if let superview = view.superview {
                    superviewZeroWidthConstraints = superview.constraints.filter { constraint in
                        (constraint.firstItem === view || constraint.secondItem === view) &&
                        constraint.firstAttribute == .width &&
                        constraint.constant == 0
                    }
                }
                
                // Remove all zero-width constraints
                (zeroWidthConstraints + superviewZeroWidthConstraints).forEach { constraint in
                    constraint.isActive = false
                }
                
                // Ensure minimum width based on content (low priority)
                let hasPositiveWidthConstraint = view.constraints.contains { constraint in
                    constraint.firstAttribute == .width && constraint.constant > 0
                }
                
                if !hasPositiveWidthConstraint {
                    let minWidth = view.widthAnchor.constraint(greaterThanOrEqualToConstant: 1)
                    minWidth.priority = .defaultLow
                    minWidth.isActive = true
                }
            }
            
            // Recursively fix subviews (but only in navigation bar context)
            for subview in view.subviews {
                fixConstraints(in: subview)
            }
        }
        
        // Apply fixes only to navigation bar areas
        for navBar in navigationBars {
            fixConstraints(in: navBar)
        }
    }
    
    /// Applies immediate constraint fixes using method swizzling approach
    private func applyImmediateConstraintFix() {
        // Use a more aggressive approach to prevent constraint conflicts
        DispatchQueue.main.async {
            self.preventConstraintConflicts()
        }
    }
    
    /// Prevents constraint conflicts by modifying UIKit behavior
    private func preventConstraintConflicts() {
        // Override constraint creation behavior
        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let window = windowScene.windows.first {
            // Apply constraint prevention recursively
            func preventConflicts(in view: UIView) {
                // Prevent zero-width constraints from being created
                if String(describing: type(of: view)).contains("ItemWrapperView") {
                    view.translatesAutoresizingMaskIntoConstraints = false
                    
                    // Set up proper constraints immediately
                    view.widthAnchor.constraint(greaterThanOrEqualToConstant: 1).isActive = true
                }
                
                // Recursively apply to subviews
                for subview in view.subviews {
                    preventConflicts(in: subview)
                }
            }
            
            preventConflicts(in: window)
        }
    }
    
    private func fixNavigationBarConstraints(in window: UIWindow) {
        // Find navigation bar and fix constraint issues
        func fixConstraints(in view: UIView) {
            for subview in view.subviews {
                // Fix specific constraint issues based on the error messages
                let className = String(describing: type(of: subview))
                
                // Target the specific wrapper view causing issues - more aggressive approach
                if className.contains("NavigationButtonBar") && className.contains("ItemWrapperView") {
                    subview.translatesAutoresizingMaskIntoConstraints = false
                    
                    // Remove ALL conflicting width constraints (not just zero-width)
                    let widthConstraints = subview.constraints.filter { constraint in
                        constraint.firstAttribute == .width
                    }
                    widthConstraints.forEach { constraint in
                        constraint.isActive = false
                    }
                    
                    // Also remove width constraints from superview that affect this view
                    if let superview = subview.superview {
                        let superviewWidthConstraints = superview.constraints.filter { constraint in
                            (constraint.firstItem === subview || constraint.secondItem === subview) &&
                            constraint.firstAttribute == .width
                        }
                        superviewWidthConstraints.forEach { constraint in
                            constraint.isActive = false
                        }
                    }
                    
                    // Set minimum width to prevent zero-width issues
                    subview.widthAnchor.constraint(greaterThanOrEqualToConstant: 1).isActive = true
                    
                    // Also fix height constraints that might be causing issues
                    let heightConstraints = subview.constraints.filter { constraint in
                        constraint.firstAttribute == .height && constraint.constant == 0
                    }
                    heightConstraints.forEach { constraint in
                        constraint.isActive = false
                    }
                    
                    // Fix button constraints inside wrapper that cause conflicts
                    for buttonSubview in subview.subviews {
                        let buttonClassName = String(describing: type(of: buttonSubview))
                        if buttonClassName.contains("_UIModernBarButton") || buttonClassName.contains("_UIButtonBarButton") {
                            // Remove trailing constraints that conflict with zero-width wrapper
                            let trailingConstraints = buttonSubview.constraints.filter { constraint in
                                constraint.firstAttribute == .trailing && (constraint.constant == 2 || constraint.constant == 7)
                            }
                            trailingConstraints.forEach { constraint in
                                constraint.isActive = false
                            }
                            
                            // Also check superview constraints
                            if let buttonSuperview = buttonSubview.superview {
                                let superviewTrailingConstraints = buttonSuperview.constraints.filter { constraint in
                                    (constraint.firstItem === buttonSubview || constraint.secondItem === buttonSubview) &&
                                    constraint.firstAttribute == .trailing &&
                                    (constraint.constant == 2 || constraint.constant == 7)
                                }
                                superviewTrailingConstraints.forEach { constraint in
                                    constraint.isActive = false
                                }
                            }
                        }
                    }
                }
                
                // Fix button bar constraint issues - more aggressive
                if subview.isKind(of: NSClassFromString("_UIButtonBar") ?? UIView.self) {
                    subview.translatesAutoresizingMaskIntoConstraints = false
                    
                    // Remove ALL width constraints that could cause conflicts
                    let widthConstraints = subview.constraints.filter { constraint in
                        constraint.firstAttribute == .width
                    }
                    widthConstraints.forEach { constraint in
                        constraint.isActive = false
                    }
                }
                
                // Fix modern bar button issues - more aggressive
                if subview.isKind(of: NSClassFromString("_UIModernBarButton") ?? UIView.self) {
                    subview.translatesAutoresizingMaskIntoConstraints = false
                    
                    // Remove conflicting trailing constraints (both 2 and 7 point constants)
                    let trailingConstraints = subview.constraints.filter { constraint in
                        constraint.firstAttribute == .trailing && (constraint.constant == 2 || constraint.constant == 7)
                    }
                    trailingConstraints.forEach { constraint in
                        constraint.isActive = false
                    }
                    
                    // Also check superview constraints that might conflict
                    if let superview = subview.superview {
                        let superviewTrailingConstraints = superview.constraints.filter { constraint in
                            (constraint.firstItem === subview || constraint.secondItem === subview) &&
                            constraint.firstAttribute == .trailing &&
                            (constraint.constant == 2 || constraint.constant == 7)
                        }
                        superviewTrailingConstraints.forEach { constraint in
                            constraint.isActive = false
                        }
                    }
                    
                    // Ensure proper content hugging and compression resistance
                    subview.setContentHuggingPriority(.required, for: .horizontal)
                    subview.setContentCompressionResistancePriority(.required, for: .horizontal)
                }
                
                // Fix UIButtonBarButton constraint issues
                if subview.isKind(of: NSClassFromString("_UIButtonBarButton") ?? UIView.self) {
                    subview.translatesAutoresizingMaskIntoConstraints = false
                    
                    // Remove conflicting constraints
                    subview.constraints.forEach { constraint in
                        if constraint.firstAttribute == .width && constraint.constant == 0 {
                            constraint.isActive = false
                        }
                    }
                    
                    // Set proper content priorities
                    subview.setContentHuggingPriority(.required, for: .horizontal)
                    subview.setContentCompressionResistancePriority(.required, for: .horizontal)
                }
                
                // Recursively fix constraints in subviews
                fixConstraints(in: subview)
            }
        }
        
        fixConstraints(in: window)
    }
}

// MARK: - Toolbar Item Fix Extension

extension View {
    /// Applies constraint fixes specifically to toolbar items to prevent layout conflicts
    func fixToolbarConstraints() -> some View {
        self
            .onAppear {
                // Apply immediate fix
                applyImmediateToolbarFix()
                
                DispatchQueue.main.async {
                    fixToolbarItemConstraints()
                }
                
                // Apply additional delayed fixes to catch constraints set up after initial load
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                    fixToolbarItemConstraints()
                }
                
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    fixToolbarItemConstraints()
                }
            }
    }
    
    /// Applies immediate toolbar constraint fixes
    private func applyImmediateToolbarFix() {
        DispatchQueue.main.async {
            self.preventToolbarConstraintConflicts()
        }
    }
    
    /// Prevents toolbar constraint conflicts proactively
    private func preventToolbarConstraintConflicts() {
        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let window = windowScene.windows.first {
            func preventToolbarConflicts(in view: UIView) {
                let className = String(describing: type(of: view))
                
                // Prevent toolbar constraint issues
                if className.contains("UIToolbar") || className.contains("_UIToolbar") {
                    view.translatesAutoresizingMaskIntoConstraints = false
                }
                
                // Prevent wrapper view issues - more aggressive approach
                if className.contains("ItemWrapperView") {
                    view.translatesAutoresizingMaskIntoConstraints = false
                    
                    // Remove problematic width constraints immediately
                    let widthConstraints = view.constraints.filter { constraint in
                        constraint.firstAttribute == .width && constraint.constant == 0
                    }
                    widthConstraints.forEach { constraint in
                        constraint.isActive = false
                    }
                    
                    // Ensure minimum width immediately
                    if view.constraints.first(where: { $0.firstAttribute == .width }) == nil {
                        view.widthAnchor.constraint(greaterThanOrEqualToConstant: 1).isActive = true
                    }
                }
                
                // Handle _UIModernBarButton constraint issues
                if className.contains("_UIModernBarButton") {
                    view.translatesAutoresizingMaskIntoConstraints = false
                    
                    // Remove conflicting trailing constraints
                    let trailingConstraints = view.constraints.filter { constraint in
                        constraint.firstAttribute == .trailing && constraint.constant == 2
                    }
                    trailingConstraints.forEach { constraint in
                        constraint.isActive = false
                    }
                }
                
                for subview in view.subviews {
                    preventToolbarConflicts(in: subview)
                }
            }
            
            preventToolbarConflicts(in: window)
        }
    }
    
    private func fixToolbarItemConstraints() {
        // Find and fix toolbar item constraints
        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let window = windowScene.windows.first {
            func fixToolbarConstraints(in view: UIView) {
                for subview in view.subviews {
                    let className = String(describing: type(of: subview))
                    
                    // Fix toolbar-specific constraint issues
                    if className.contains("UIToolbar") || className.contains("_UIToolbar") {
                        subview.translatesAutoresizingMaskIntoConstraints = false
                        
                        // Remove problematic constraints
                        subview.constraints.forEach { constraint in
                            if constraint.firstAttribute == .width && constraint.constant == 0 {
                                constraint.isActive = false
                            }
                        }
                    }
                    
                    // Fix navigation bar button wrapper issues - enhanced
                    if className.contains("ItemWrapperView") {
                        subview.translatesAutoresizingMaskIntoConstraints = false
                        
                        // Remove all problematic width constraints
                        let problematicConstraints = subview.constraints.filter { constraint in
                            constraint.firstAttribute == .width && constraint.constant == 0
                        }
                        problematicConstraints.forEach { constraint in
                            constraint.isActive = false
                        }
                        
                        // Ensure minimum width
                        if subview.constraints.first(where: { $0.firstAttribute == .width }) == nil {
                            subview.widthAnchor.constraint(greaterThanOrEqualToConstant: 1).isActive = true
                        }
                    }
                    
                    // Fix _UIModernBarButton constraint issues
                    if className.contains("_UIModernBarButton") {
                        subview.translatesAutoresizingMaskIntoConstraints = false
                        
                        // Remove conflicting trailing constraints (both 2 and 7 point constants)
                        let trailingConstraints = subview.constraints.filter { constraint in
                            constraint.firstAttribute == .trailing && (constraint.constant == 2 || constraint.constant == 7)
                        }
                        trailingConstraints.forEach { constraint in
                            constraint.isActive = false
                        }
                        
                        // Also check superview constraints
                        if let superview = subview.superview {
                            let superviewTrailingConstraints = superview.constraints.filter { constraint in
                                (constraint.firstItem === subview || constraint.secondItem === subview) &&
                                constraint.firstAttribute == .trailing &&
                                (constraint.constant == 2 || constraint.constant == 7)
                            }
                            superviewTrailingConstraints.forEach { constraint in
                                constraint.isActive = false
                            }
                        }
                    }
                    
                    fixToolbarConstraints(in: subview)
                }
            }
            
            fixToolbarConstraints(in: window)
        }
    }
}

// MARK: - Global Constraint Prevention

/// Global constraint prevention that runs at app startup
///
/// Note: This is a singleton that persists for the app's lifetime.
/// The monitoringTimer runs continuously and is never invalidated in production.
/// See Phase 3.1 of health check plan for optimization.
class ConstraintPreventionManager {
    static let shared = ConstraintPreventionManager()
    
    private var monitoringTimer: Timer?
    
    private init() {
        setupGlobalConstraintPrevention()
        startContinuousMonitoring()
    }
    
    private func setupGlobalConstraintPrevention() {
        // Set up global constraint prevention
        NotificationCenter.default.addObserver(
            forName: UIApplication.didFinishLaunchingNotification,
            object: nil,
            queue: .main
        ) { _ in
            self.applyGlobalConstraintFixes()
        }
        
        // Also apply fixes when app becomes active
        NotificationCenter.default.addObserver(
            forName: UIApplication.didBecomeActiveNotification,
            object: nil,
            queue: .main
        ) { _ in
            self.applyGlobalConstraintFixes()
        }
    }
    
    /// Starts continuous monitoring to catch constraint issues as they occur
    ///
    /// Note: Disabled to save CPU/battery. Relying on onAppear and notification-based fixes instead.
    /// If constraint warnings reappear, investigate root cause rather than polling.
    private func startContinuousMonitoring() {
        // Disabled - rely on onAppear and notification-based fixes
        // If constraint issues persist, consider throttled approach (5s interval) or fix at source
        monitoringTimer = nil
    }
    
    deinit {
        monitoringTimer?.invalidate()
    }
    
    private func applyGlobalConstraintFixes() {
        // Apply fixes to all existing windows
        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene {
            for window in windowScene.windows {
                self.preventConstraintConflicts(in: window)
            }
        }
    }
    
    private func preventConstraintConflicts(in window: UIWindow) {
        func preventConflicts(in view: UIView) {
            let className = String(describing: type(of: view))
            
            // Prevent zero-width constraints - Enhanced
            if className.contains("ItemWrapperView") {
                view.translatesAutoresizingMaskIntoConstraints = false
                
                // Aggressively remove ALL zero-width constraints
                let zeroWidthConstraints = view.constraints.filter { constraint in
                    constraint.firstAttribute == .width && constraint.constant == 0
                }
                zeroWidthConstraints.forEach { constraint in
                    constraint.isActive = false
                }
                
                // Also check superview constraints that might affect this view
                if let superview = view.superview {
                    let superviewConstraints = superview.constraints.filter { constraint in
                        (constraint.firstItem === view || constraint.secondItem === view) &&
                        constraint.firstAttribute == .width && constraint.constant == 0
                    }
                    superviewConstraints.forEach { constraint in
                        constraint.isActive = false
                    }
                }
                
                // Set minimum width constraint if none exists
                if view.constraints.first(where: { $0.firstAttribute == .width }) == nil {
                    view.widthAnchor.constraint(greaterThanOrEqualToConstant: 1).isActive = true
                }
            }
            
            // Also fix button bar constraints
            if className.contains("ButtonBar") {
                view.translatesAutoresizingMaskIntoConstraints = false
                
                // Remove zero-width constraints
                view.constraints.forEach { constraint in
                    if constraint.firstAttribute == .width && constraint.constant == 0 {
                        constraint.isActive = false
                    }
                }
            }
            
            // Fix _UIModernBarButton constraint issues
            if className.contains("_UIModernBarButton") {
                view.translatesAutoresizingMaskIntoConstraints = false
                
                // Remove conflicting trailing constraints (both 2 and 7 point constants)
                let trailingConstraints = view.constraints.filter { constraint in
                    constraint.firstAttribute == .trailing && (constraint.constant == 2 || constraint.constant == 7)
                }
                trailingConstraints.forEach { constraint in
                    constraint.isActive = false
                }
                
                // Also check superview constraints
                if let superview = view.superview {
                    let superviewTrailingConstraints = superview.constraints.filter { constraint in
                        (constraint.firstItem === view || constraint.secondItem === view) &&
                        constraint.firstAttribute == .trailing &&
                        (constraint.constant == 2 || constraint.constant == 7)
                    }
                    superviewTrailingConstraints.forEach { constraint in
                        constraint.isActive = false
                    }
                }
            }
            
            for subview in view.subviews {
                preventConflicts(in: subview)
            }
        }
        
        preventConflicts(in: window)
    }
}

