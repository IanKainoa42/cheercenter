//
//  StuntGroupViewModel.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import CoreData
import Foundation


@MainActor
public class StuntGroupViewModel: ObservableObject, BaseViewModel {
    @Published public var viewState = ViewState()

    // MARK: - Published Properties
    @Published var stuntGroups: [StuntGroup] = []
    @Published var isDataLoaded = false

    // Cached data to avoid repeated fetches
    @Published var athletes: [Athlete] = []

    // MARK: - Properties
    private(set) var team: Team?
    private var lastTeamID: UUID?
    private var cacheTimestamp: CFAbsoluteTime?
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
        // ⚡ Bolt: Use CFAbsoluteTimeGetCurrent() instead of Date() to avoid object allocation overhead
        return CFAbsoluteTimeGetCurrent() - timestamp > cacheValidityDuration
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
                            sortDescriptors: [NSSortDescriptor(key: "name", ascending: true)],
                            relationshipKeyPathsForPrefetching: [
                                "flyer", "spotter", "mainBase", "sideBase", "frontSpot", "skills"
                            ])
                    async let athletes: [Athlete] = try self.coreDataService
                        .fetchForTeamInBackground(
                            entityName: "Athlete", team: team,
                            sortDescriptors: [NSSortDescriptor(key: "name", ascending: true)])
                    return try await (stuntGroups, athletes)
                },
                onSuccess: { stuntGroups, athletes in
                    guard !Task.isCancelled else { return }
                    self.stuntGroups = stuntGroups
                    self.athletes = athletes
                    self.isDataLoaded = true
                    self.lastTeamID = team.id
                    self.cacheTimestamp = CFAbsoluteTimeGetCurrent()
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
                        !providedName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        finalGroupName = providedName
                    } else if let skill = skill {
                        finalGroupName = StuntGroupNamingUtils.generateName(
                            for: skill, team: teamInContext, context: context)
                    } else {
                        // Auto-generate name from flyer if available, otherwise use default
                        let flyerInContext = self.resolve(flyer, in: context)
                        finalGroupName = StuntGroupNamingUtils.generateNameFromFlyer(
                            flyerInContext, team: teamInContext, context: context)
                    }

                    if let validationError = ValidationUtils.validateNotEmpty(
                        finalGroupName, fieldName: "Stunt group name") {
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

                    // If a skill is provided, associate it and propagate to section siblings
                    if let skill,
                        let skillInContext = context.object(with: skill.objectID) as? Skill {
                        skillInContext.addToStuntGroups(stuntGroup)
                        SkillStuntAssignmentService.propagateStuntGroupsWithinSection(
                            for: skillInContext)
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
        AppLogger.info("Attempting to delete stunt group", category: .business)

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
                        "Found stunt group, deleting",
                        category: .coreData)
                    context.delete(stuntGroupInContext)
                    return ()
                }
            },
            onSuccess: { [weak self] _ in
                AppLogger.info(
                    "Successfully deleted stunt group", category: .business)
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
    private func resolve<T: NSManagedObject>(_ object: T?, in context: NSManagedObjectContext) -> T? {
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

    /// Ensures a stunt/toss skill has the requested number of full groups.
    /// Missing groups are created with generic placeholder athletes so the user
    /// can refine assignments later without building a roster first.
    func setAssignedGroupCount(
        for skill: Skill,
        team: Team,
        count: Int
    ) async throws {
        let targetCount = max(0, count)

        await withLoading(
            operation: {
                try await self.coreDataService.performInBackgroundAndSave { context in
                    guard
                        let teamInContext = context.object(with: team.objectID) as? Team,
                        let skillInContext = context.object(with: skill.objectID) as? Skill
                    else {
                        throw StuntGroupError.objectNotFound("skill")
                    }

                    var assignedGroups = Array(skillInContext.stuntGroups as? Set<StuntGroup> ?? [])
                        .sorted(by: Self.sortStuntGroups)

                    if targetCount > assignedGroups.count {
                        for _ in assignedGroups.count..<targetCount {
                            let positions = Self.makePlaceholderPositions(for: teamInContext, in: context)
                            let stuntGroup = StuntGroup(context: context)
                            stuntGroup.id = UUID()
                            stuntGroup.name = StuntGroupNamingUtils.generateName(
                                for: skillInContext,
                                team: teamInContext,
                                context: context
                            )
                            stuntGroup.createdDate = Date()
                            stuntGroup.team = teamInContext
                            stuntGroup.flyer = positions.flyer
                            stuntGroup.spotter = positions.spotter
                            stuntGroup.mainBase = positions.mainBase
                            stuntGroup.sideBase = positions.sideBase
                            stuntGroup.frontSpot = nil
                            skillInContext.addToStuntGroups(stuntGroup)
                            assignedGroups.append(stuntGroup)
                        }
                    } else if targetCount < assignedGroups.count {
                        // Remove excess groups from this skill AND section siblings
                        for stuntGroup in assignedGroups.suffix(assignedGroups.count - targetCount) {
                            skillInContext.removeFromStuntGroups(stuntGroup)
                            SkillStuntAssignmentService.propagateStuntGroupRemovalWithinSection(
                                stuntGroup, removedFrom: skillInContext)
                        }
                    }

                    // Propagate any newly added groups to section siblings
                    SkillStuntAssignmentService.propagateStuntGroupsWithinSection(
                        for: skillInContext)

                    return ()
                }
            },
            onSuccess: { _ in
                self.forceRefresh()
            }
        )
    }

    private static func sortStuntGroups(lhs: StuntGroup, rhs: StuntGroup) -> Bool {
        let lhsDate = lhs.createdDate ?? .distantPast
        let rhsDate = rhs.createdDate ?? .distantPast
        if lhsDate != rhsDate {
            return lhsDate < rhsDate
        }
        return (lhs.name ?? "") < (rhs.name ?? "")
    }

    private static func makePlaceholderPositions(
        for team: Team,
        in context: NSManagedObjectContext
    ) -> (flyer: Athlete, spotter: Athlete, mainBase: Athlete, sideBase: Athlete) {
        let flyer = createPlaceholderAthlete(for: team, in: context)
        let spotter = createPlaceholderAthlete(for: team, in: context)
        let mainBase = createPlaceholderAthlete(for: team, in: context)
        let sideBase = createPlaceholderAthlete(for: team, in: context)
        return (flyer, spotter, mainBase, sideBase)
    }

    static func createPlaceholderAthlete(
        for team: Team,
        in context: NSManagedObjectContext
    ) -> Athlete {
        let athlete = Athlete(context: context)
        athlete.id = UUID()
        athlete.name = nextPlaceholderAthleteName(for: team, in: context)
        athlete.team = team
        return athlete
    }

    static func nextPlaceholderAthleteName(
        for team: Team,
        in context: NSManagedObjectContext
    ) -> String {
        let request: NSFetchRequest<Athlete> = Athlete.fetchRequest()
        request.predicate = NSPredicate(format: "team == %@", team)
        request.includesPendingChanges = true

        let athletes = (try? context.fetch(request)) ?? []
        let highestIndex = athletes
            .compactMap { athlete -> Int? in
                guard let name = athlete.name?.trimmingCharacters(in: .whitespacesAndNewlines) else {
                    return nil
                }
                guard name.lowercased().hasPrefix("athlete ") else { return nil }
                return Int(name.dropFirst("Athlete ".count))
            }
            .max() ?? 0

        return "Athlete \(highestIndex + 1)"
    }
}
