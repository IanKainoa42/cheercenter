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
    case objectNotFound(String)

    var errorDescription: String? {
        switch self {
        case .noTeamSelected:
            return "No team selected for stunt group"
        case .validationFailed(let message):
            return message
        case .coreDataError(let error):
            return "Database error: \(error.localizedDescription)"
        case .objectNotFound(let objectType):
            return "Failed to find \(objectType) in the database. It may have been deleted."
        }
    }
}

@MainActor
public final class StuntGroupViewModel: ObservableObject, BaseViewModel {
    @Published public var viewState = ViewState()

    // MARK: - Published Properties
    @Published var stuntGroups: [StuntGroup] = []
    @Published var isDataLoaded = false

    // Cached data to avoid repeated fetches
    @Published var athletes: [Athlete] = []

    // MARK: - Properties
    private(set) var team: Team?
    private var lastTeamID: UUID?
    private var cacheTimestamp: Date?
    private let cacheValidityDuration: TimeInterval = 30.0
    private var loadingTask: Task<Void, Never>?
    private let coreDataService: BaseCoreDataService

    // MARK: - Initialization

    init(coreDataService: BaseCoreDataService? = nil) {
        self.coreDataService = coreDataService ?? BaseCoreDataService()
    }

    func setTeam(_ team: Team) {
        self.team = team

        if lastTeamID != team.id || shouldRefreshCache() {
            loadDataForTeam(team)
        }
    }

    // MARK: - Computed Properties

    /// Computed property to provide compatibility with views expecting 'items'
    var items: [StuntGroup] {
        stuntGroups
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
        return Date().timeIntervalSince(timestamp) > cacheValidityDuration
    }

    private func loadDataForTeam(_ team: Team) {
        // Cancel any existing loading task to prevent race conditions.
        loadingTask?.cancel()

        loadingTask = Task {
            await withLoading(
                operation: {
                    async let stuntGroups: [StuntGroup] = try self.coreDataService
                        .fetchForTeamInBackground(
                            entityName: "StuntGroup", team: team,
                            sortDescriptors: [NSSortDescriptor(key: "name", ascending: true)])
                    async let athletes: [Athlete] = try self.coreDataService
                        .fetchForTeamInBackground(
                            entityName: "Athlete", team: team,
                            sortDescriptors: [NSSortDescriptor(key: "name", ascending: true)])
                    return try await (stuntGroups, athletes)
                },
                onSuccess: { (stuntGroups, athletes) in
                    guard !Task.isCancelled else { return }
                    self.stuntGroups = stuntGroups
                    self.athletes = athletes
                    self.isDataLoaded = true
                    self.lastTeamID = team.id
                    self.cacheTimestamp = Date()
                }
            )
        }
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

        await withLoading(
            operation: {
                try await self.coreDataService.performInBackgroundAndSave { context in
                    let teamInContext = context.object(with: team.objectID) as? Team
                    let finalGroupName: String
                    if let providedName = groupName,
                        !providedName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    {
                        finalGroupName = providedName
                    } else if let skill = skill {
                        finalGroupName = StuntGroupNamingUtils.generateName(
                            for: skill, team: teamInContext, context: context)
                    } else {
                        finalGroupName = StuntGroupNamingUtils.generateName(
                            for: "Stunt", team: teamInContext, context: context)
                    }

                    if let validationError = ValidationUtils.validateNotEmpty(
                        finalGroupName, fieldName: "Stunt group name")
                    {
                        throw StuntGroupError.validationFailed(validationError)
                    }

                    let stuntGroup = StuntGroup(context: context)
                    stuntGroup.id = UUID()
                    stuntGroup.name = finalGroupName
                    stuntGroup.createdDate = Date()
                    stuntGroup.team = teamInContext

                    // Assign athletes to positions
                    self.setPositions(
                        stuntGroup, flyer: flyer, spotter: spotter, mainBase: mainBase,
                        sideBase: sideBase, frontSpot: frontSpot, in: context)

                    // If a skill is provided, associate it
                    if let skill,
                        let skillInContext = context.object(with: skill.objectID) as? Skill
                    {
                        skillInContext.addToStuntGroups(stuntGroup)
                    }

                    return stuntGroup
                }
            },
            onSuccess: { (_: StuntGroup) in
                self.forceRefresh()
            })
    }

    /// Delete a stunt group
    /// - Parameter stuntGroup: The stunt group to delete
    func deleteStuntGroup(_ stuntGroup: StuntGroup) async throws {
        let stuntGroupName = stuntGroup.name ?? "Unknown"
        AppLogger.info("Attempting to delete stunt group: \(stuntGroupName)", category: .business)

        await withLoading(
            operation: {
                try await self.coreDataService.performInBackgroundAndSave { context in
                    AppLogger.info(
                        "Deleting stunt group in background context", category: .coreData)
                    guard
                        let stuntGroupInContext = context.object(with: stuntGroup.objectID)
                            as? StuntGroup
                    else {
                        AppLogger.error(
                            "ERROR: Could not find stunt group in context", category: .coreData)
                        throw StuntGroupError.objectNotFound("stunt group")
                    }
                    AppLogger.info(
                        "Found stunt group, deleting: \(stuntGroupInContext.name ?? "Unknown")",
                        category: .coreData)
                    context.delete(stuntGroupInContext)
                    return ()
                }
            },
            onSuccess: { [weak self] _ in
                AppLogger.info(
                    "Successfully deleted stunt group: \(stuntGroupName)", category: .business)
                // The `onSuccess` closure is already on the main actor.
                self?.forceRefresh()
            })
    }

    /// Update a stunt group's athlete positions
    /// Note: Names are auto-generated and cannot be edited
    /// - Parameters:
    ///   - stuntGroup: The stunt group to update
    ///   - name: Ignored - names are auto-generated and cannot be changed
    ///   - flyer: New flyer athlete (nil to clear)
    ///   - spotter: New spotter athlete (nil to clear)
    ///   - mainBase: New main base athlete (nil to clear)
    ///   - sideBase: New side base athlete (nil to clear)
    ///   - frontSpot: New front spot athlete (nil to clear)
    /// - Throws: StuntGroupError if the stunt group cannot be found
    // swiftlint:disable:next function_parameter_count
    func updateStuntGroup(
        _ stuntGroup: StuntGroup, name: String, flyer: Athlete?, spotter: Athlete?,
        mainBase: Athlete?, sideBase: Athlete?, frontSpot: Athlete?
    ) async throws {  // swiftlint:disable:this function_body_length
        await withLoading(
            operation: {
                try await self.coreDataService.performInBackgroundAndSave { context in
                    guard
                        let stuntGroupInContext = context.object(with: stuntGroup.objectID)
                            as? StuntGroup
                    else {
                        throw StuntGroupError.objectNotFound("stunt group")
                    }

                    // Names are auto-generated and cannot be edited - keep the existing name
                    // The name parameter is kept for API compatibility but is ignored

                    // Use helper method to set positions
                    self.setPositions(
                        stuntGroupInContext, flyer: flyer, spotter: spotter, mainBase: mainBase,
                        sideBase: sideBase, frontSpot: frontSpot, in: context)

                    return stuntGroupInContext
                }
            },
            onSuccess: { _ in
                // The `onSuccess` closure is already on the main actor.
                self.forceRefresh()
            })
    }

    // MARK: - Helper Methods

    /// Safely resolves a managed object in the given context.
    private func resolve<T: NSManagedObject>(_ object: T?, in context: NSManagedObjectContext) -> T?
    {
        guard let object = object else { return nil }
        return context.object(with: object.objectID) as? T
    }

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
        stuntGroup.flyer = resolve(flyer, in: context)
        stuntGroup.spotter = resolve(spotter, in: context)
        stuntGroup.mainBase = resolve(mainBase, in: context)
        stuntGroup.sideBase = resolve(sideBase, in: context)
        stuntGroup.frontSpot = resolve(frontSpot, in: context)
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
    ) async throws {
        // This now delegates to the consolidated addStuntGroup method, propagating any errors.
        try await addStuntGroup(
            flyer: flyer,
            spotter: spotter,
            mainBase: mainBase, sideBase: sideBase, frontSpot: frontSpot,
            forSkill: skill
        )
    }
}
