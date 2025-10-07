import Foundation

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
    /// - Parameter newConfiguration: The new cache configuration to apply
    func updateConfiguration(_ newConfiguration: CacheConfiguration) {
        configuration = newConfiguration
        
        // Persist to UserDefaults with error handling
        do {
            let data = try JSONEncoder().encode(newConfiguration)
            UserDefaults.standard.set(data, forKey: "CacheConfiguration")
        } catch {
            print("Failed to persist cache configuration: \(error.localizedDescription)")
        }
    }
    
    /// Reset to default configuration
    func resetToDefault() {
        updateConfiguration(.default)
    }
    
}


