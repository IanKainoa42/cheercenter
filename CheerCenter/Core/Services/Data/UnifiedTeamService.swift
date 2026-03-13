//
//  UnifiedTeamService.swift
//  CheerCenter
//
//  Created by refactoring on 10/18/25.
//

import CoreData
import Foundation
import SwiftUI

/// Team service that combines CRUD operations and data loading
/// Provides comprehensive team management with integrated data loading and caching
@MainActor
final class TeamService: TeamServiceProtocol, ObservableObject {
    // MARK: - Published Properties

    @Published private(set) var athleteCount: Int = 0
    @Published private(set) var sessionCount: Int = 0
    @Published private(set) var skillCount: Int = 0

    // MARK: - Private Properties

    private var currentTeam: Team?
    private var cacheTimestamp: Date?
    private let cacheValidityDuration: TimeInterval

    // MARK: - Initialization

    nonisolated let context: NSManagedObjectContext

    init(
        context: NSManagedObjectContext,
        cacheValidityDuration: TimeInterval = AppConfiguration.Cache.validityDuration
    ) {
        self.context = context
        self.cacheValidityDuration = cacheValidityDuration
    }

    // Convenience initializer for production use (avoids triggering PersistenceController during tests)
    convenience init(cacheValidityDuration: TimeInterval = AppConfiguration.Cache.validityDuration)
    {
        // Only access PersistenceController.shared when not in test mode
        if TestConfig.kIsRunningTests {
            AppLogger.coreData(
                "UnifiedTeamService convenience init used during tests.", level: .warning)
        }
        self.init(
            context: PersistenceController.shared.container.viewContext,
            cacheValidityDuration: cacheValidityDuration)
    }

    // MARK: - DataServiceProtocol Implementation

    func save() throws {
        try MainActor.assumeIsolated {
            guard context.hasChanges else { return }
            try context.save()
        }
    }

    func rollback() {
        MainActor.assumeIsolated {
            context.rollback()
        }
    }

    func refresh<T: NSManagedObject>(_ object: T) {
        MainActor.assumeIsolated {
            context.refresh(object, mergeChanges: false)
        }
    }

    // MARK: - TeamServiceProtocol Implementation (CRUD Operations)

    func createTeam(name: String, level: Int16, division: String?) throws -> Team {
        try createTeam(
            name: name,
            level: level,
            division: division,
            configuredAthleteCount: 0
        )
    }

    func createTeam(
        name: String,
        level: Int16,
        division: String?,
        configuredAthleteCount: Int16
    ) throws -> Team {
        try MainActor.assumeIsolated {
            // Validate input parameters
            let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmedName.isEmpty else {
                throw DataServiceError.invalidParameter("Team name cannot be empty")
            }

            guard !trimmedName.localizedCaseInsensitiveContains("Seeded Team") else {
                throw DataServiceError.invalidParameter("Placeholder team names are not allowed")
            }

            guard level >= 1 && level <= 7 else {
                throw DataServiceError.invalidParameter("Team level must be between 1 and 7")
            }

            guard configuredAthleteCount >= 0 else {
                throw DataServiceError.invalidParameter("Configured athlete count cannot be negative")
            }

            let team = Team(context: context)
            team.id = UUID()
            team.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
            team.level = level
            team.division = division
            team.configuredAthleteCount = configuredAthleteCount
            team.createdDate = Date()

            // Automatically create routine with Section 1
            let routine = Routine(context: context)
            routine.id = UUID()
            routine.createdDate = Date()
            routine.team = team

            let section1 = Section(context: context)
            section1.id = UUID()
            section1.name = "Section 1"
            section1.order = 1
            section1.routine = routine

            try save()
            return team
        }
    }

    func fetchTeams() throws -> [Team] {
        try MainActor.assumeIsolated {
            let request: NSFetchRequest<Team> = Team.fetchRequest()
            request.sortDescriptors = [NSSortDescriptor(key: "name", ascending: true)]
            return try context.fetch(request)
        }
    }

    func updateTeam(_ team: Team, name: String?, level: Int16?, division: String?)
        throws
    {
        try MainActor.assumeIsolated {
            // Validate input parameters
            if let name = name {
                let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !trimmedName.isEmpty else {
                    throw DataServiceError.invalidParameter("Team name cannot be empty")
                }

                guard !trimmedName.localizedCaseInsensitiveContains("Seeded Team") else {
                    throw DataServiceError.invalidParameter(
                        "Placeholder team names are not allowed")
                }

                team.name = trimmedName
            }

            if let level = level {
                guard level >= 1 && level <= 7 else {
                    throw DataServiceError.invalidParameter("Team level must be between 1 and 7")
                }
                team.level = level
            }

            if let division = division {
                team.division = division.isEmpty ? nil : division
            }

            // Ensure required fields are set for existing teams
            if team.createdDate == nil {
                team.createdDate = Date()
            }

            try save()
        }
    }

    func deleteTeam(_ team: Team) throws {
        try MainActor.assumeIsolated {
            context.delete(team)
            try save()
        }
    }

    func addAthlete(to team: Team, name: String) throws -> Athlete {
        try MainActor.assumeIsolated {
            let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
            // Validate input parameters
            guard !trimmedName.isEmpty else {
                throw DataServiceError.invalidParameter("Athlete name cannot be empty")
            }

            // Validate against forbidden names
            let forbiddenNames = ["athlete", "new athlete"]
            if forbiddenNames.contains(trimmedName.lowercased()) {
                throw DataServiceError.invalidParameter(
                    "Please enter a specific name instead of 'Athlete' or 'New Athlete'")
            }

            guard team.managedObjectContext == context else {
                throw DataServiceError.invalidParameter("Team must be in the same context")
            }

            let athlete = Athlete(context: context)
            athlete.id = UUID()
            athlete.name = trimmedName

            // Parse and set name components
            let parsed = AthleteNameFormatter.parseName(trimmedName)
            athlete.firstName = parsed.first
            athlete.lastName = parsed.last

            athlete.team = team

            try save()
            return athlete
        }
    }

    func removeAthlete(_ athlete: Athlete, from team: Team) throws {
        try MainActor.assumeIsolated {
            context.delete(athlete)
            try save()
        }
    }

    // MARK: - Data Loading (from TeamDataService)

    /// Load counts for a team (uses direct relationship access for performance)
    func loadCounts(for team: Team) {
        // Check if we need to refresh data
        guard currentTeam?.id != team.id || shouldRefreshCache() else {
            return
        }

        currentTeam = team

        // Use direct relationship access - fast and reliable
        athleteCount = team.effectiveAthleteCount
        sessionCount = team.practiceSessions?.count ?? 0
        skillCount = team.routine?.skills?.count ?? 0
        cacheTimestamp = Date()
    }

    /// Refresh counts for the current team
    func refreshCounts() {
        guard let team = currentTeam else { return }
        cacheTimestamp = nil  // Invalidate cache
        loadCounts(for: team)
    }

    /// Check if cache is stale and refresh if needed
    @discardableResult
    func refreshIfStale() -> Bool {
        guard let team = currentTeam else { return false }

        if shouldRefreshCache() {
            loadCounts(for: team)
            return true
        }
        return false
    }

    /// Force refresh data regardless of cache validity
    func forceRefresh() {
        guard let team = currentTeam else { return }
        cacheTimestamp = nil
        loadCounts(for: team)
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

    /// Get routine status color based on skill count
    var routineStatusColor: Color {
        AppConfiguration.RoutineStatus.color(for: skillCount)
    }

    /// Reset all counts to zero
    func resetCounts() {
        athleteCount = 0
        sessionCount = 0
        skillCount = 0
        cacheTimestamp = nil
    }

    /// Load data for a team (alias for loadCounts for backward compatibility)
    func loadDataForTeam(_ team: Team) {
        loadCounts(for: team)
    }

    /// Force clear loading state (no-op for simplified service)
    func forceClearLoading() {
        // No loading state to clear in simplified service
    }

    // MARK: - Private Helpers

    private func shouldRefreshCache() -> Bool {
        guard let timestamp = cacheTimestamp else { return true }
        return Date().timeIntervalSince(timestamp) > cacheValidityDuration
    }
}
