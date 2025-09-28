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

// MARK: - Cache Configuration

/// Configuration for cache behavior across the app
struct CacheConfiguration {
    static let `default` = CacheConfiguration()
    
    let teamDataCacheDuration: TimeInterval
    let stuntGroupCacheDuration: TimeInterval
    let autoRefreshOnAppear: Bool
    
    init(
        teamDataCacheDuration: TimeInterval = 30.0,
        stuntGroupCacheDuration: TimeInterval = 30.0,
        autoRefreshOnAppear: Bool = true
    ) {
        self.teamDataCacheDuration = teamDataCacheDuration
        self.stuntGroupCacheDuration = stuntGroupCacheDuration
        self.autoRefreshOnAppear = autoRefreshOnAppear
    }
    
    /// Short cache duration for frequently changing data
    static let short = CacheConfiguration(
        teamDataCacheDuration: 10.0,
        stuntGroupCacheDuration: 10.0
    )
    
    /// Long cache duration for stable data
    static let long = CacheConfiguration(
        teamDataCacheDuration: 120.0,
        stuntGroupCacheDuration: 120.0
    )
    
    /// No cache - always refresh
    static let noCache = CacheConfiguration(
        teamDataCacheDuration: 0.0,
        stuntGroupCacheDuration: 0.0
    )
}

