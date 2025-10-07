//
//  CacheRefreshModifier.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import SwiftUI

/// A view modifier that automatically refreshes caches when the view appears
struct CacheRefreshModifier: ViewModifier {
    let refreshAction: () -> Void
    let shouldRefresh: Bool
    
    init(refreshAction: @escaping () -> Void, shouldRefresh: Bool = true) {
        self.refreshAction = refreshAction
        self.shouldRefresh = shouldRefresh
    }
    
    func body(content: Content) -> some View {
        content
            .onAppear {
                if shouldRefresh {
                    refreshAction()
                }
            }
    }
}

/// A view modifier that refreshes caches if they are stale when the view appears
struct CacheRefreshIfStaleModifier: ViewModifier {
    let refreshIfStaleAction: () -> Bool
    let fallbackRefreshAction: (() -> Void)?
    
    init(refreshIfStaleAction: @escaping () -> Bool, fallbackRefreshAction: (() -> Void)? = nil) {
        self.refreshIfStaleAction = refreshIfStaleAction
        self.fallbackRefreshAction = fallbackRefreshAction
    }
    
    func body(content: Content) -> some View {
        content
            .onAppear {
                let wasRefreshed = refreshIfStaleAction()
                if !wasRefreshed {
                    fallbackRefreshAction?()
                }
            }
    }
}

// MARK: - View Extensions

extension View {
    /// Automatically refresh cache when view appears
    func refreshCacheOnAppear(_ refreshAction: @escaping () -> Void, shouldRefresh: Bool = true) -> some View {
        modifier(CacheRefreshModifier(refreshAction: refreshAction, shouldRefresh: shouldRefresh))
    }
    
    /// Refresh cache only if stale when view appears
    func refreshCacheIfStaleOnAppear(
        _ refreshIfStaleAction: @escaping () -> Bool,
        fallback: (() -> Void)? = nil
    ) -> some View {
        modifier(CacheRefreshIfStaleModifier(
            refreshIfStaleAction: refreshIfStaleAction,
            fallbackRefreshAction: fallback
        ))
    }
}

// MARK: - Cache Configuration (Moved to separate file to avoid conflicts)
