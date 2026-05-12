import CoreData
import Foundation

/// A generic base ViewModel for managing a list of Core Data entities associated with a Team.
/// It handles fetching, caching, and basic state management.
enum ListManagerError: Error {
    case teamNotSet
}

/// It handles fetching, caching, and basic state management.
@MainActor
class ListManagerViewModel<T: NSManagedObject>: ObservableObject, BaseViewModel {
    @Published var viewState = ViewState()

    // MARK: - Published Properties
    @Published var items: [T] = []
    @Published var isDataLoaded = false

    // MARK: - Properties
    private(set) var team: Team?
    private let entityName: String
    private let sortDescriptors: [NSSortDescriptor]

    // MARK: - Dependencies

    private let coreDataService: BaseCoreDataService

    // MARK: - Cache Management
    private var lastTeamID: UUID?
    private var cacheTimestamp: CFAbsoluteTime?
    private let cacheValidityDuration: TimeInterval
    private var loadingTask: Task<Void, Never>?

    // MARK: - Initialization

    /// Initializes the ViewModel.
    /// - Parameters:
    ///   - entityName: The name of the Core Data entity to manage.
    ///   - sortDescriptors: An array of sort descriptors for fetching.
    ///   - cacheValidityDuration: The duration for which the cache is considered valid. Defaults to 30 seconds.
    ///   - coreDataService: The Core Data service to use. If nil, uses the default service.
    init(
        entityName: String, sortDescriptors: [NSSortDescriptor],
        cacheValidityDuration: TimeInterval = 30.0, coreDataService: BaseCoreDataService? = nil
    ) {
        self.entityName = entityName
        self.sortDescriptors = sortDescriptors
        self.cacheValidityDuration = cacheValidityDuration
        self.coreDataService = coreDataService ?? BaseCoreDataService()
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
        cacheTimestamp = nil  // Invalidate cache
        loadDataForTeam(team)
    }

    // MARK: - Data Loading

    private func shouldRefreshCache() -> Bool {
        guard let timestamp = cacheTimestamp else { return true }
        // ⚡ Bolt: Use CFAbsoluteTimeGetCurrent() instead of Date() to avoid object allocation overhead
        return CFAbsoluteTimeGetCurrent() - timestamp > cacheValidityDuration
    }

    private func loadDataForTeam(_ team: Team) {
        // Cancel any existing loading task to prevent race conditions.
        loadingTask?.cancel()

        loadingTask = Task { [weak self] in
            guard let self else { return }
            await withLoading(
                operation: { [weak self] in
                    guard let self else { throw NSError(domain: "ListManager", code: -1) }
                    return try await self.coreDataService.fetchForTeamInBackground(
                        entityName: self.entityName,
                        team: team,
                        sortDescriptors: self.sortDescriptors
                    ) as [T]
                },
                onSuccess: { [weak self] fetchedItems in
                    guard let self, !Task.isCancelled else { return }
                    self.items = fetchedItems
                    self.isDataLoaded = true
                    self.lastTeamID = team.id
                    self.cacheTimestamp = CFAbsoluteTimeGetCurrent()
                },
                onError: { error in
                    guard !Task.isCancelled else { return }
                    self.items = []
                    self.isDataLoaded = false
                    AppLogger.error(
                        "Error loading \(self.entityName): \(error.localizedDescription)",
                        category: .coreData)
                }
            )
        }
    }
}
