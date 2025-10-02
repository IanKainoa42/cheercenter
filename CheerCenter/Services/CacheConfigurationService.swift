import Foundation
import SwiftUI

/// Service for managing cache configuration across the app
@MainActor
class CacheConfigurationService: ObservableObject {
    static let shared = CacheConfigurationService()
    
    @Published var configuration: CacheConfiguration
    
    private init() {
        // Load from UserDefaults or use default
        if let data = UserDefaults.standard.data(forKey: "CacheConfiguration"),
           let config = try? JSONDecoder().decode(CacheConfiguration.self, from: data) {
            self.configuration = config
        } else {
            self.configuration = .default
        }
    }
    
    /// Update cache configuration and persist to UserDefaults
    func updateConfiguration(_ newConfiguration: CacheConfiguration) {
        configuration = newConfiguration
        
        // Persist to UserDefaults
        if let data = try? JSONEncoder().encode(newConfiguration) {
            UserDefaults.standard.set(data, forKey: "CacheConfiguration")
        }
    }
    
    /// Reset to default configuration
    func resetToDefault() {
        updateConfiguration(.default)
    }
    
    /// Create a TeamDataService with current configuration
    func createTeamDataService() -> TeamDataService {
        return TeamDataService(cacheValidityDuration: configuration.teamDataCacheDuration)
    }
    
    /// Create a StuntGroupViewModel with current configuration
    func createStuntGroupViewModel() -> StuntGroupViewModel {
        return StuntGroupViewModel(cacheValidityDuration: configuration.stuntGroupCacheDuration)
    }
}

// MARK: - CacheConfiguration Codable Support (moved to CacheConfiguration.swift)

// MARK: - Debug Cache Information

extension CacheConfigurationService {
    /// Get debug information about cache status
    func getDebugInfo() -> [String: Any] {
        return [
            "teamDataCacheDuration": configuration.teamDataCacheDuration,
            "stuntGroupCacheDuration": configuration.stuntGroupCacheDuration,
            "autoRefreshOnAppear": configuration.autoRefreshOnAppear,
            "lastUpdated": Date()
        ]
    }
    
    /// Print cache configuration to console
    func printConfiguration() {
        print("📊 Cache Configuration:")
        print("   Team Data Cache: \(configuration.teamDataCacheDuration)s")
        print("   Stunt Group Cache: \(configuration.stuntGroupCacheDuration)s")
        print("   Auto Refresh on Appear: \(configuration.autoRefreshOnAppear)")
    }
}

