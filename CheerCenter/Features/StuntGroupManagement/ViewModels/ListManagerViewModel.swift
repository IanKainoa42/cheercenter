import CoreData
import Foundation

/// A generic base ViewModel for managing a list of Core Data entities associated with a Team.
/// It handles fetching, caching, and basic state management.
@MainActor
class ListManagerViewModel<T: NSManagedObject>: BaseViewModelImpl {
    
    // MARK: - Published Properties
    @Published var items: [T] = []
    @Published var isDataLoaded = false
    
    // MARK: - Properties
    private(set) var team: Team?
    private let entityName: String
    private let sortDescriptors: [NSSortDescriptor]
    
    // MARK: - Cache Management
    private var lastTeamID: UUID?
    private var cacheTimestamp: Date?
    private let cacheValidityDuration: TimeInterval
    
    // MARK: - Initialization
    
    /// Initializes the ViewModel.
    /// - Parameters:
    ///   - entityName: The name of the Core Data entity to manage.
    ///   - sortDescriptors: An array of sort descriptors for fetching.
    ///   - cacheValidityDuration: The duration for which the cache is considered valid. Defaults to 30 seconds.
    ///   - coreDataService: The Core Data service to use. If nil, uses the default service.
    init(entityName: String, sortDescriptors: [NSSortDescriptor], cacheValidityDuration: TimeInterval = 30.0, coreDataService: BaseCoreDataService? = nil) {
        self.entityName = entityName
        self.sortDescriptors = sortDescriptors
        self.cacheValidityDuration = cacheValidityDuration
        super.init(coreDataService: coreDataService)
    }
    
    // MARK: - Public API
    
    /// Sets the team and triggers a data load if necessary.
    /// - Parameter team: The team to load data for.
    func setTeam(_ team: Team) {
        self.team = team
        
        if lastTeamID != team.id || shouldRefreshCache() {
            loadDataForTeam(team)
        }
    }
    
    /// Forces a data refresh, ignoring the cache.
    func forceRefresh() {
        guard let team = team else { return }
        cacheTimestamp = nil // Invalidate cache
        loadDataForTeam(team)
    }
    
    // MARK: - Data Loading
    
    private func shouldRefreshCache() -> Bool {
        guard let timestamp = cacheTimestamp else { return true }
        return Date().timeIntervalSince(timestamp) > cacheValidityDuration
    }
    
    private func loadDataForTeam(_ team: Team) {
        Task {
            guard !isLoading else { return }
            
            await withLoading(
                operation: { [weak self] in
                    guard let self = self else { throw StuntGroupError.noTeamSelected }
                    
                    let fetchedItems = try await self.coreDataService.fetchForTeamInBackground(
                        entityName: self.entityName,
                        team: team,
                        sortDescriptors: self.sortDescriptors
                    ) as [T]
                    
                    return fetchedItems
                },
                onSuccess: { fetchedItems in
                    self.items = fetchedItems
                    self.isDataLoaded = true
                    self.lastTeamID = team.id
                    self.cacheTimestamp = Date()
                },
                onError: { error in
                    self.setError("Failed to load \(self.entityName) data: \(error.localizedDescription)")
                }
            )
        }
    }
}