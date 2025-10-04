//
//  CacheConfiguration.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import Foundation

// MARK: - Cache Configuration

/// Configuration for cache behavior across the app
struct CacheConfiguration: Codable {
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

// MARK: - CacheConfiguration Codable Support

extension CacheConfiguration {
    enum CodingKeys: String, CodingKey {
        case teamDataCacheDuration
        case stuntGroupCacheDuration
        case autoRefreshOnAppear
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        teamDataCacheDuration = try container.decode(TimeInterval.self, forKey: .teamDataCacheDuration)
        stuntGroupCacheDuration = try container.decode(TimeInterval.self, forKey: .stuntGroupCacheDuration)
        autoRefreshOnAppear = try container.decodeIfPresent(Bool.self, forKey: .autoRefreshOnAppear) ?? true
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(teamDataCacheDuration, forKey: .teamDataCacheDuration)
        try container.encode(stuntGroupCacheDuration, forKey: .stuntGroupCacheDuration)
        try container.encode(autoRefreshOnAppear, forKey: .autoRefreshOnAppear)
    }
}
