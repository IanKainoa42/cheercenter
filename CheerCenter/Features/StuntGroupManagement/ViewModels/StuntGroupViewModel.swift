//
//  StuntGroupViewModel.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import CoreData
import Foundation

enum StuntGroupError: LocalizedError {
    case noTeamSelected
    case validationFailed(String)
    case coreDataError(Error)
    
    var errorDescription: String? {
        switch self {
        case .noTeamSelected:
            return "No team selected for stunt group"
        case .validationFailed(let message):
            return message
        case .coreDataError(let error):
            return "Database error: \(error.localizedDescription)"
        }
    }
}

@MainActor
final class StuntGroupViewModel: BaseViewModelImpl {
    
    // Cached data to avoid repeated fetches
    @Published var stuntGroups: [StuntGroup] = []
    @Published var athletes: [Athlete] = []
    @Published var isDataLoaded = false
    
    private var team: Team?
    
    // Cache management
    private var lastTeamID: UUID?
    private var cacheTimestamp: Date?
    private let cacheValidityDuration: TimeInterval
    
    // MARK: - Initialization
    
    init(cacheValidityDuration: TimeInterval = 30.0) {
        self.cacheValidityDuration = cacheValidityDuration
        super.init()
    }
    
    func setTeam(_ team: Team) {
        self.team = team
        
        // Check if we need to refresh data
        if lastTeamID != team.id || shouldRefreshCache() {
            loadDataForTeam(team)
        }
    }
    
    private func shouldRefreshCache() -> Bool {
        guard let timestamp = cacheTimestamp else { return true }
        return Date().timeIntervalSince(timestamp) > cacheValidityDuration
    }
    
    private func loadDataForTeam(_ team: Team) {
        Task {
            // Check loading state inside Task to avoid race condition
            guard !isLoading else { return }
            
            await withLoading(
                operation: { [weak self] in
                    guard let self = self else { throw NSError(domain: "StuntGroupViewModel", code: 1, userInfo: [NSLocalizedDescriptionKey: "ViewModel deallocated"]) }
                    
                    // Fetch stunt groups and athletes in parallel
                    async let stuntGroupsTask = self.coreDataService.fetchForTeamInBackground(
                        entityName: "StuntGroup",
                        team: team,
                        sortDescriptors: [NSSortDescriptor(key: "name", ascending: true)]
                    ) as [StuntGroup]
                    
                    async let athletesTask = self.coreDataService.fetchForTeamInBackground(
                        entityName: "Athlete",
                        team: team,
                        sortDescriptors: [NSSortDescriptor(key: "name", ascending: true)]
                    ) as [Athlete]
                    
                    let (fetchedStuntGroups, fetchedAthletes) = try await (stuntGroupsTask, athletesTask)
                    
                    return (fetchedStuntGroups, fetchedAthletes)
                },
                onSuccess: { fetchedStuntGroups, fetchedAthletes in
                    self.stuntGroups = fetchedStuntGroups
                    self.athletes = fetchedAthletes
                    self.isDataLoaded = true
                    self.lastTeamID = team.id
                    self.cacheTimestamp = Date()
                },
                onError: { error in
                    self.setError("Failed to load data: \(error.localizedDescription)")
                }
            )
        }
    }
    
    /// Ensure data is loaded for the current team (uses cache if valid)
    func ensureDataLoaded() {
        guard let team = team else { return }
        loadDataForTeam(team)
    }
    
    /// Refresh data if cache is stale
    /// Returns true if data was refreshed, false if cache was still valid
    @discardableResult
    func refreshIfNeeded() -> Bool {
        guard let team = team else { return false }
        
        if shouldRefreshCache() {
            loadDataForTeam(team)
            return true
        }
        return false
    }
    
    /// Force refresh data regardless of cache validity
    func forceRefresh() {
        guard let team = team else { return }
        cacheTimestamp = nil // Invalidate cache
        loadDataForTeam(team)
    }
    
    /// Check if cache is currently stale
    var isCacheStale: Bool {
        shouldRefreshCache()
    }
    
    /// Get time remaining until cache expires
    var cacheTimeRemaining: TimeInterval? {
        guard let timestamp = cacheTimestamp else { return nil }
        let elapsed = Date().timeIntervalSince(timestamp)
        let remaining = cacheValidityDuration - elapsed
        return max(0, remaining)
    }
    
    /// Add a new stunt group with the specified positions
    /// - Parameters:
    ///   - flyer: Optional flyer athlete
    ///   - spotter: Optional spotter athlete
    ///   - mainBase: Optional main base athlete
    ///   - sideBase: Optional side base athlete
    ///   - frontSpot: Optional front spot athlete
    ///   - groupName: Optional custom name for the group.
    ///   - forSkill: Optional skill to associate this stunt group with.
    /// - Throws: StuntGroupError if validation fails or no team is selected
    func addStuntGroup(
        flyer: Athlete? = nil,
        spotter: Athlete? = nil,
        mainBase: Athlete? = nil,
        sideBase: Athlete? = nil,
        frontSpot: Athlete? = nil,
        groupName: String? = nil,
        forSkill skill: Skill? = nil
    ) async throws {
        guard let team = team else {
            throw StuntGroupError.noTeamSelected
        }
        
        let finalGroupName = groupName ?? StuntGroupNamingUtils.generateName(for: skill?.name ?? "Stunt")
        if let validationError = validateNotEmpty(finalGroupName, fieldName: "Stunt group name") {
            throw StuntGroupError.validationFailed(validationError)
        }
        
        let newStuntGroup = try await coreDataService.performInBackgroundAndSave { context in
            let stuntGroup = StuntGroup(context: context)
            stuntGroup.id = UUID()
            stuntGroup.name = finalGroupName
            stuntGroup.createdDate = Date()
            stuntGroup.team = context.object(with: team.objectID) as? Team

            // Assign athletes to positions
            self.setPositions(stuntGroup, flyer: flyer, spotter: spotter, mainBase: mainBase, sideBase: sideBase, frontSpot: frontSpot, in: context)

            // If a skill is provided, associate it
            if let skill, let skillInContext = context.object(with: skill.objectID) as? Skill {
                skillInContext.addToStuntGroups(stuntGroup)
            }

            return stuntGroup
        }
        
        // Update UI on main thread
        await MainActor.run {
            self.stuntGroups.append(newStuntGroup)
            self.stuntGroups.sort { $0.name ?? "" < $1.name ?? "" } // Maintain sort order
            self.resetForm()
        }
    }
    
    /// Delete a stunt group
    /// - Parameter stuntGroup: The stunt group to delete
    func deleteStuntGroup(_ stuntGroup: StuntGroup) async {
        await performCoreDataOperationAndSave(
            operation: { context in
                guard let stuntGroupInContext = context.object(with: stuntGroup.objectID) as? StuntGroup else { return () }
                context.delete(stuntGroupInContext)
                return ()
            },
            onSuccess: { _ in
                // Mutate local state for instant UI update
                self.stuntGroups.removeAll { $0.objectID == stuntGroup.objectID }
            }
        )
    }
    
    /// Update a stunt group's name and athlete positions
    /// - Parameters:
    ///   - stuntGroup: The stunt group to update
    ///   - name: New name for the group
    ///   - flyer: New flyer athlete (nil to clear)
    ///   - spotter: New spotter athlete (nil to clear)
    ///   - mainBase: New main base athlete (nil to clear)
    ///   - sideBase: New side base athlete (nil to clear)
    ///   - frontSpot: New front spot athlete (nil to clear)
    /// - Throws: StuntGroupError if the stunt group cannot be found
    // swiftlint:disable:next function_parameter_count
    func updateStuntGroup(_ stuntGroup: StuntGroup, name: String, flyer: Athlete?, spotter: Athlete?, mainBase: Athlete?, sideBase: Athlete?, frontSpot: Athlete?) async throws {
        let updatedStuntGroup = try await coreDataService.performInBackgroundAndSave { context in
            guard let stuntGroupInContext = context.object(with: stuntGroup.objectID) as? StuntGroup else {
                throw StuntGroupError.coreDataError(NSError(domain: "StuntGroupViewModel", code: 100, userInfo: [NSLocalizedDescriptionKey: "Failed to find stunt group in context"]))
            }
            stuntGroupInContext.name = name
            
            // Use helper method to set positions
            self.setPositions(stuntGroupInContext, flyer: flyer, spotter: spotter, mainBase: mainBase, sideBase: sideBase, frontSpot: frontSpot, in: context)

            return stuntGroupInContext
        }
        
        // Update UI on main thread
        await MainActor.run {
            // Find and replace the updated group for instant UI update
            if let index = self.stuntGroups.firstIndex(where: { $0.objectID == updatedStuntGroup.objectID }) {
                self.stuntGroups[index] = updatedStuntGroup
                self.stuntGroups.sort { $0.name ?? "" < $1.name ?? "" } // Re-sort if name changed
            }
        }
    }
    
    override func resetForm() {
        super.resetForm()
    }
    
    // MARK: - Helper Methods
    
    /// Set all position assignments for a stunt group
    /// - Parameters:
    ///   - stuntGroup: The stunt group to update
    ///   - flyer: Flyer athlete (nil to clear)
    ///   - spotter: Spotter athlete (nil to clear)
    ///   - mainBase: Main base athlete (nil to clear)
    ///   - sideBase: Side base athlete (nil to clear)
    ///   - frontSpot: Front spot athlete (nil to clear)
    ///   - context: The managed object context to use
    private func setPositions(
        _ stuntGroup: StuntGroup,
        flyer: Athlete?,
        spotter: Athlete?,
        mainBase: Athlete?,
        sideBase: Athlete?,
        frontSpot: Athlete?,
        in context: NSManagedObjectContext
    ) {
        func assign<T: NSManagedObject>(_ athlete: T?) -> T? {
            guard let athlete = athlete else { return nil }
            return context.object(with: athlete.objectID) as? T
        }
    
        stuntGroup.flyer = assign(flyer)
        stuntGroup.spotter = assign(spotter)
        stuntGroup.mainBase = assign(mainBase)
        stuntGroup.sideBase = assign(sideBase)
        stuntGroup.frontSpot = assign(frontSpot)
    }
    
    // MARK: - Dynamic Stunt Group Creation
    
    /// Create a stunt group dynamically for a skill with automatic name generation
    /// - Parameters:
    ///   - skill: The skill to create the group for
    ///   - team: The team the group belongs to
    ///   - flyer: Optional flyer athlete
    ///   - spotter: Optional spotter athlete
    ///   - mainBase: Optional main base athlete
    ///   - sideBase: Optional side base athlete
    ///   - frontSpot: Optional front spot athlete
    // swiftlint:disable:next function_parameter_count
    func createDynamicStuntGroup(
        for skill: Skill,
        team: Team,
        flyer: Athlete?,
        spotter: Athlete?,
        mainBase: Athlete?,
        sideBase: Athlete?,
        frontSpot: Athlete?
    ) async {
        // This now delegates to the consolidated addStuntGroup method
        try? await addStuntGroup(
            flyer: flyer, spotter: spotter,
            mainBase: mainBase, sideBase: sideBase, frontSpot: frontSpot,
            forSkill: skill
        )
    }
}
