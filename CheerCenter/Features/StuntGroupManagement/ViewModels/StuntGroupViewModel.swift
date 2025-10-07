//
//  StuntGroupViewModel.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import CoreData
import Foundation
import SwiftUI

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
class StuntGroupViewModel: BaseViewModelImpl {
    @Published var showingAddStuntGroup = false
    @Published var newStuntGroupName = ""
    @Published var selectedFlyer: Athlete?
    @Published var selectedSpotter: Athlete?
    @Published var selectedMainBase: Athlete?
    @Published var selectedSideBase: Athlete?
    @Published var selectedFrontSpot: Athlete?
    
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
        guard !isLoading else { return }
        
        Task {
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
                errorMessage: { _ in "Failed to load data" },
                onSuccess: { (fetchedStuntGroups, fetchedAthletes) in
                    self.stuntGroups = fetchedStuntGroups
                    self.athletes = fetchedAthletes
                    self.isDataLoaded = true
                    self.lastTeamID = team.id
                    self.cacheTimestamp = Date()
                }
            )
        }
    }
    
    func refreshData() {
        guard let team = team else { return }
        loadDataForTeam(team)
    }
    
    /// Check if cache is stale and refresh if needed
    /// Returns true if data was refreshed, false if cache was still valid
    @discardableResult
    func refreshIfStale() -> Bool {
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
    
    func addStuntGroup() async throws {
        guard let team = team else {
            throw StuntGroupError.noTeamSelected
        }
        
        if let validationError = validateNotEmpty(newStuntGroupName, fieldName: "Stunt group name") {
            throw StuntGroupError.validationFailed(validationError)
        }
        
        _ = try await coreDataService.performInBackgroundAndSave { context in
            let stuntGroup = StuntGroup(context: context)
            stuntGroup.id = UUID()
            stuntGroup.name = self.newStuntGroupName
            stuntGroup.createdDate = Date()
            stuntGroup.team = context.object(with: team.objectID) as? Team

            // Convert athletes to background context
            if let flyer = self.selectedFlyer {
                stuntGroup.flyer = context.object(with: flyer.objectID) as? Athlete
            }
            if let spotter = self.selectedSpotter {
                stuntGroup.spotter = context.object(with: spotter.objectID) as? Athlete
            }
            if let mainBase = self.selectedMainBase {
                stuntGroup.mainBase = context.object(with: mainBase.objectID) as? Athlete
            }
            if let sideBase = self.selectedSideBase {
                stuntGroup.sideBase = context.object(with: sideBase.objectID) as? Athlete
            }
            if let frontSpot = self.selectedFrontSpot {
                stuntGroup.frontSpot = context.object(with: frontSpot.objectID) as? Athlete
            }

            return stuntGroup
        }
        
        // Update UI on main thread
        await MainActor.run {
            self.resetForm()
            self.refreshData() // Refresh cached data
        }
    }
    
    func deleteStuntGroup(_ stuntGroup: StuntGroup) async {
        await performCoreDataOperationAndSave(
            operation: { context in
                guard let stuntGroupInContext = context.object(with: stuntGroup.objectID) as? StuntGroup else { return () }
                context.delete(stuntGroupInContext)
                return ()
            },
            onSuccess: { _ in
                self.refreshData() // Refresh cached data
            }
        )
    }
    
    // swiftlint:disable:next function_parameter_count
    func updateStuntGroup(_ stuntGroup: StuntGroup, name: String, flyer: Athlete?, spotter: Athlete?, mainBase: Athlete?, sideBase: Athlete?, frontSpot: Athlete?) async throws {
        _ = try await coreDataService.performInBackgroundAndSave { context in
            guard let stuntGroupInContext = context.object(with: stuntGroup.objectID) as? StuntGroup else {
                throw StuntGroupError.coreDataError(NSError(domain: "StuntGroupViewModel", code: 100, userInfo: [NSLocalizedDescriptionKey: "Failed to find stunt group in context"]))
            }
            stuntGroupInContext.name = name
            
            // Convert athletes to background context
            if let flyer { stuntGroupInContext.flyer = context.object(with: flyer.objectID) as? Athlete } else { stuntGroupInContext.flyer = nil }
            if let spotter { stuntGroupInContext.spotter = context.object(with: spotter.objectID) as? Athlete } else { stuntGroupInContext.spotter = nil }
            if let mainBase { stuntGroupInContext.mainBase = context.object(with: mainBase.objectID) as? Athlete } else { stuntGroupInContext.mainBase = nil }
            if let sideBase { stuntGroupInContext.sideBase = context.object(with: sideBase.objectID) as? Athlete } else { stuntGroupInContext.sideBase = nil }
            if let frontSpot { stuntGroupInContext.frontSpot = context.object(with: frontSpot.objectID) as? Athlete } else { stuntGroupInContext.frontSpot = nil }

            return stuntGroupInContext
        }
        
        // Update UI on main thread
        await MainActor.run {
            self.refreshData() // Refresh cached data
        }
    }
    
    override func resetForm() {
        super.resetForm()
        newStuntGroupName = ""
        selectedFlyer = nil
        selectedSpotter = nil
        selectedMainBase = nil
        selectedSideBase = nil
        selectedFrontSpot = nil
        showingAddStuntGroup = false
    }
    
    // MARK: - Cached Data Access
    
    func getStuntGroups(for team: Team) -> [StuntGroup] {
        // Use cached data if available and for the same team
        if lastTeamID == team.id && isDataLoaded {
            return stuntGroups
        }
        
        // If not loaded or different team, trigger load
        if lastTeamID != team.id {
            setTeam(team)
        }
        
        return stuntGroups
    }
    
    func getAthletes(for team: Team) -> [Athlete] {
        // Use cached data if available and for the same team
        if lastTeamID == team.id && isDataLoaded {
            return athletes
        }
        
        // If not loaded or different team, trigger load
        if lastTeamID != team.id {
            setTeam(team)
        }
        
        return athletes
    }
    
    // MARK: - Helper Methods
    
    private func setPositions(
        _ stuntGroup: StuntGroup,
        flyer: Athlete?,
        spotter: Athlete?,
        mainBase: Athlete?,
        sideBase: Athlete?,
        frontSpot: Athlete?,
        in context: NSManagedObjectContext
    ) {
        if let flyer { stuntGroup.flyer = context.object(with: flyer.objectID) as? Athlete } else { stuntGroup.flyer = nil }
        if let spotter { stuntGroup.spotter = context.object(with: spotter.objectID) as? Athlete } else { stuntGroup.spotter = nil }
        if let mainBase { stuntGroup.mainBase = context.object(with: mainBase.objectID) as? Athlete } else { stuntGroup.mainBase = nil }
        if let sideBase { stuntGroup.sideBase = context.object(with: sideBase.objectID) as? Athlete } else { stuntGroup.sideBase = nil }
        if let frontSpot { stuntGroup.frontSpot = context.object(with: frontSpot.objectID) as? Athlete } else { stuntGroup.frontSpot = nil }
    }
    
    // Accessors moved to extension
    
    // MARK: - Dynamic Stunt Group Creation
    
    // swiftlint:disable:next function_parameter_count
    func createDynamicStuntGroup(
        for skill: Skill,
        team: Team,
        flyer: Athlete?,
        spotter: Athlete?,
        mainBase: Athlete?,
        sideBase: Athlete?,
        frontSpot: Athlete?,
        context: NSManagedObjectContext
    ) async {
        await performCoreDataOperationAndSave(
            operation: { backgroundContext in
                guard let skillInContext = backgroundContext.object(with: skill.objectID) as? Skill else {
                    throw StuntGroupError.coreDataError(NSError(domain: "StuntGroupViewModel", code: 200, userInfo: [NSLocalizedDescriptionKey: "Failed to find skill in context"]))
                }
                guard let teamInContext = backgroundContext.object(with: team.objectID) as? Team else {
                    throw StuntGroupError.coreDataError(NSError(domain: "StuntGroupViewModel", code: 201, userInfo: [NSLocalizedDescriptionKey: "Failed to find team in context"]))
                }
                
                // Create new stunt group with generated name
                let stuntGroup = StuntGroup(context: backgroundContext)
                stuntGroup.id = UUID()
                stuntGroup.name = self.generateStuntGroupName(for: skillInContext.name ?? "Stunt")
                stuntGroup.createdDate = Date()
                stuntGroup.team = teamInContext
                
                // Add stunt group to skill's stunt groups
                skillInContext.addToStuntGroups(stuntGroup)
                
                // Assign athletes to positions
                self.setPositions(
                    stuntGroup,
                    flyer: flyer,
                    spotter: spotter,
                    mainBase: mainBase,
                    sideBase: sideBase,
                    frontSpot: frontSpot,
                    in: backgroundContext
                )
                
                return stuntGroup
            },
            onSuccess: { (_: StuntGroup) in
                self.refreshData()
            }
        )
    }
    
    private func generateStuntGroupName(for skillName: String) -> String {
        // Generate a concise name based on skill name
        let cleanSkillName = skillName.replacingOccurrences(of: " ", with: "")
        return "\(cleanSkillName)Group"
    }
    
    // swiftlint:disable:next function_parameter_count
    func createDynamicStuntGroupForAttempt(
        skill: Skill,
        attemptNumber: Int,
        team: Team,
        flyer: Athlete?,
        spotter: Athlete?,
        mainBase: Athlete?,
        sideBase: Athlete?,
        frontSpot: Athlete?,
        context: NSManagedObjectContext
    ) async {
        await performCoreDataOperationAndSave(
            operation: { backgroundContext in
                guard let skillInContext = backgroundContext.object(with: skill.objectID) as? Skill else {
                    throw StuntGroupError.coreDataError(NSError(domain: "StuntGroupViewModel", code: 300, userInfo: [NSLocalizedDescriptionKey: "Failed to find skill in context"]))
                }
                guard let teamInContext = backgroundContext.object(with: team.objectID) as? Team else {
                    throw StuntGroupError.coreDataError(NSError(domain: "StuntGroupViewModel", code: 301, userInfo: [NSLocalizedDescriptionKey: "Failed to find team in context"]))
                }
                
                // Find or create the specific attempt
                var attempt: SkillAttempt
                if let existingAttempt = skillInContext.attempts?.first(where: { attempt in
                    (attempt as? SkillAttempt)?.attemptNumber == Int16(attemptNumber)
                }) as? SkillAttempt {
                    attempt = existingAttempt
                } else {
                    attempt = SkillAttempt(context: backgroundContext)
                    attempt.attemptNumber = Int16(attemptNumber)
                    attempt.skill = skillInContext
                }
                
                var stuntGroup: StuntGroup
                
                // Check if attempt already has a stunt group
                if let existingStuntGroup = attempt.stuntGroup {
                    // Update existing stunt group
                    stuntGroup = existingStuntGroup
                } else {
                    // Create new stunt group with generated name
                    stuntGroup = StuntGroup(context: backgroundContext)
                    stuntGroup.id = UUID()
                    stuntGroup.name = self.generateStuntGroupName(for: "\(skillInContext.name ?? "Stunt")_Attempt\(attemptNumber)")
                    stuntGroup.createdDate = Date()
                    stuntGroup.team = teamInContext
                    
                    // Assign stunt group to attempt
                    attempt.stuntGroup = stuntGroup
                    attempt.isAssigned = true
                }
                
                // Assign athletes to positions
                self.setPositions(
                    stuntGroup,
                    flyer: flyer,
                    spotter: spotter,
                    mainBase: mainBase,
                    sideBase: sideBase,
                    frontSpot: frontSpot,
                    in: backgroundContext
                )
                
                return stuntGroup
            },
            onSuccess: { (_: StuntGroup) in
                self.refreshData() // Refresh cached data
                // Also refresh the main view context to ensure UI updates
                Task {
                    await MainActor.run {
                        self.coreDataService.context.refreshAllObjects()
                    }
                }
            }
        )
    }
    
    // MARK: - Category Management
    
    // Category helpers moved to extension
    
    // MARK: - Form Management
}
