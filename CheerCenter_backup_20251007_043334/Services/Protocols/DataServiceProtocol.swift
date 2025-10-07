import Foundation
import CoreData

// MARK: - Protocol Overview
// This file defines service protocols for Core Data operations.
// Core Data entity types (Team, Athlete, Skill, etc.) are auto-generated
// from the CheerCenter.xcdatamodeld model file and available throughout the module.
//
// Protocol Version: 1.0
// Last Updated: October 2024
// Breaking Changes: None since initial version

// MARK: - Service Error Types

/// Specific error types for data service operations
/// Provides detailed error information for better error handling and recovery
/// 
/// ## Error Recovery Guidelines:
/// - `contextNotFound`: Check if Core Data stack is properly initialized
/// - `entityCreationFailed`: Verify entity name and Core Data model
/// - `fetchFailed`: Check predicate syntax and entity relationships
/// - `saveFailed`: Handle validation errors and constraint violations
/// - `validationFailed`: Review business logic and data constraints
/// - `invalidParameter`: Validate input parameters before service calls
/// - `relationshipConstraintViolation`: Check Core Data relationship rules
enum DataServiceError: Error, LocalizedError {
    case contextNotFound
    case entityCreationFailed(String)
    case fetchFailed(NSError)
    case saveFailed(NSError)
    case validationFailed(String)
    case invalidParameter(String)
    case relationshipConstraintViolation(String)
    
    var errorDescription: String? {
        switch self {
        case .contextNotFound:
            return "Core Data context not available"
        case .entityCreationFailed(let entityName):
            return "Failed to create entity: \(entityName)"
        case .fetchFailed(let error):
            return "Fetch operation failed: \(error.localizedDescription)"
        case .saveFailed(let error):
            return "Save operation failed: \(error.localizedDescription)"
        case .validationFailed(let message):
            return "Validation failed: \(message)"
        case .invalidParameter(let parameter):
            return "Invalid parameter: \(parameter)"
        case .relationshipConstraintViolation(let message):
            return "Relationship constraint violation: \(message)"
        }
    }
}

// MARK: - Core Data Service Protocol

/// Base protocol for all Core Data service operations
/// Provides common functionality for context management and basic operations
/// 
/// ## Implementation Example:
/// ```swift
/// class MyService: DataServiceProtocol {
///     let context: NSManagedObjectContext
///     
///     init(context: NSManagedObjectContext) {
///         self.context = context
///     }
///     
///     func save() throws {
///         try context.save()
///     }
///     
///     func rollback() {
///         context.rollback()
///     }
///     
///     func refresh<T: NSManagedObject>(_ object: T) {
///         context.refresh(object, mergeChanges: true)
///     }
/// }
/// ```
protocol DataServiceProtocol: AnyObject {
    /// The managed object context used for Core Data operations
    var context: NSManagedObjectContext { get }
    
    /// Saves all pending changes to the persistent store
    /// - Throws: `DataServiceError.saveFailed` if save operation fails
    func save() throws
    
    /// Discards all pending changes without saving
    func rollback()
    
    /// Refreshes a managed object from the persistent store
    /// - Parameter object: The managed object to refresh
    func refresh<T: NSManagedObject>(_ object: T)
}

// MARK: - Async Data Service Protocol

/// Base protocol for async Core Data service operations
/// Extends DataServiceProtocol with async capabilities for background operations
/// 
/// This protocol provides thread-safe background execution for Core Data operations
/// that may be computationally expensive or should not block the main thread.
/// 
/// ## Thread Safety Guidelines:
/// - Always use background contexts for heavy operations
/// - Never pass managed objects between threads; use object IDs instead
/// - Background operations should not access UI elements
/// - Use `performWithBackgroundContext` for Core Data operations
/// - Use `performInBackground` for non-Core Data computations
/// 
/// ## Usage Examples:
/// ```swift
/// // For Core Data operations:
/// let result = try await service.performWithBackgroundContext { context in
///     let fetchRequest = NSFetchRequest<Team>(entityName: "Team")
///     return try context.fetch(fetchRequest)
/// }
/// 
/// // For non-Core Data computations:
/// let processedData = try await service.performInBackground {
///     return expensiveComputation(data)
/// }
/// ```
protocol AsyncDataServiceProtocol: DataServiceProtocol {
    /// Performs an operation on a background thread
    /// - Parameter operation: The operation to perform
    /// - Returns: The result of the operation
    /// - Throws: Any errors thrown by the operation
    /// - Note: The operation runs on a background queue and should not access UI elements
    /// - Warning: Do not pass managed objects between threads; use object IDs instead
    /// - Important: Use this method for non-Core Data computations only
    func performInBackground<T>(_ operation: @escaping () throws -> T) async throws -> T
    
    /// Performs an operation with a background Core Data context
    /// - Parameter operation: The operation to perform with the context
    /// - Returns: The result of the operation
    /// - Throws: Any errors thrown by the operation
    /// - Note: The provided context is a background context suitable for heavy operations
    /// - Warning: Do not access the main context from within the operation
    /// - Important: Use this method for Core Data operations that need background execution
    func performWithBackgroundContext<T>(_ operation: @escaping (NSManagedObjectContext) throws -> T) async throws -> T
}

// MARK: - CRUD Operations Protocol

/// Generic protocol for Create, Read, Update, Delete operations on Core Data entities
/// Provides standardized CRUD functionality for any managed object type
/// 
/// ## Implementation Example:
/// ```swift
/// class TeamCRUDService: CRUDServiceProtocol {
///     typealias EntityType = Team
///     let context: NSManagedObjectContext
///     
///     init(context: NSManagedObjectContext) {
///         self.context = context
///     }
///     
///     func create() throws -> Team {
///         return Team(context: context)
///     }
///     
///     func fetch(predicate: NSPredicate?, sortDescriptors: [NSSortDescriptor]?) throws -> [Team] {
///         let request = NSFetchRequest<Team>(entityName: "Team")
///         request.predicate = predicate
///         request.sortDescriptors = sortDescriptors
///         return try context.fetch(request)
///     }
///     
///     // ... implement other CRUD methods
/// }
/// ```
protocol CRUDServiceProtocol: DataServiceProtocol {
    /// The specific Core Data entity type this service operates on
    /// Must be a Core Data managed object to ensure type safety
    associatedtype EntityType: NSManagedObject
    
    /// Creates a new entity instance
    /// - Returns: A new managed object of the specified entity type
    /// - Throws: `DataServiceError.entityCreationFailed` if entity creation fails
    func create() throws -> EntityType
    
    /// Fetches entities matching the specified criteria
    /// - Parameters:
    ///   - predicate: Optional predicate to filter results
    ///   - sortDescriptors: Optional sort descriptors for ordering results
    /// - Returns: Array of matching entities
    /// - Throws: `DataServiceError.fetchFailed` if fetch operation fails
    func fetch(predicate: NSPredicate?, sortDescriptors: [NSSortDescriptor]?) throws -> [EntityType]
    
    /// Fetches the first entity matching the specified criteria
    /// - Parameter predicate: Optional predicate to filter results
    /// - Returns: The first matching entity, or nil if none found
    /// - Throws: `DataServiceError.fetchFailed` if fetch operation fails
    func fetchFirst(predicate: NSPredicate?) throws -> EntityType?
    
    /// Deletes a specific entity
    /// - Parameter entity: The entity to delete
    /// - Throws: `DataServiceError.saveFailed` if deletion fails
    func delete(_ entity: EntityType) throws
    
    /// Deletes all entities matching the specified criteria
    /// - Parameter predicate: Optional predicate to filter entities for deletion
    /// - Throws: `DataServiceError.saveFailed` if bulk deletion fails
    func deleteAll(predicate: NSPredicate?) throws
}

// MARK: - Team Service Protocol

/// Service protocol for team management operations
/// Handles creation, modification, and athlete management for teams
/// 
/// ## Testing Example:
/// ```swift
/// func testCreateTeam() throws {
///     let service = TeamService(context: testContext)
///     let team = try service.createTeam(name: "Test Team", level: 3, division: "Senior")
///     XCTAssertEqual(team.name, "Test Team")
///     XCTAssertEqual(team.level, 3)
///     XCTAssertEqual(team.division, "Senior")
/// }
/// ```
protocol TeamServiceProtocol: DataServiceProtocol {
    /// Creates a new team with the specified properties
    /// - Parameters:
    ///   - name: The team name (must not be empty)
    ///   - level: The USASF level (must be between 1 and 7 inclusive)
    ///   - division: Optional division classification
    /// - Returns: The newly created team
    /// - Throws: `DataServiceError.invalidParameter` if level is not 1-7 or name is empty
    /// - Throws: `DataServiceError.entityCreationFailed` if team creation fails
    func createTeam(name: String, level: Int16, division: String?) throws -> Team
    
    /// Fetches all teams in the system
    /// - Returns: Array of all teams
    /// - Throws: `DataServiceError.fetchFailed` if fetch operation fails
    func fetchTeams() throws -> [Team]
    
    /// Updates an existing team's properties
    /// - Parameters:
    ///   - team: The team to update
    ///   - name: Optional new name (must not be empty if provided)
    ///   - level: Optional new level (must be between 1 and 7 inclusive if provided)
    ///   - division: Optional new division
    /// - Throws: `DataServiceError.invalidParameter` if level is not 1-7 or name is empty
    /// - Throws: `DataServiceError.saveFailed` if update operation fails
    func updateTeam(_ team: Team, name: String?, level: Int16?, division: String?) throws
    
    /// Deletes a team and all associated data
    /// - Parameter team: The team to delete
    /// - Throws: `DataServiceError.saveFailed` if deletion fails
    func deleteTeam(_ team: Team) throws
    
    /// Adds a new athlete to the specified team
    /// - Parameters:
    ///   - team: The team to add the athlete to
    ///   - name: The athlete's name (must not be empty)
    /// - Returns: The newly created athlete
    /// - Throws: `DataServiceError.invalidParameter` if name is empty
    /// - Throws: `DataServiceError.entityCreationFailed` if athlete creation fails
    func addAthlete(to team: Team, name: String) throws -> Athlete
    
    /// Removes an athlete from the specified team
    /// - Parameters:
    ///   - athlete: The athlete to remove
    ///   - team: The team to remove the athlete from
    /// - Throws: `DataServiceError.saveFailed` if removal fails
    func removeAthlete(_ athlete: Athlete, from team: Team) throws
}

// MARK: - Skill Service Protocol

/// Service protocol for skill management operations
/// Handles creation, modification, and assignment of skills to athletes
protocol SkillServiceProtocol: DataServiceProtocol {
    /// Creates a new skill with the specified properties
    /// - Parameters:
    ///   - name: The skill name (must not be empty)
    ///   - difficulty: The skill difficulty level (must be from predefined set)
    ///   - sectionName: Optional section name for organization
    /// - Returns: The newly created skill
    /// - Throws: `DataServiceError.invalidParameter` if name is empty or difficulty is invalid
    /// - Throws: `DataServiceError.entityCreationFailed` if skill creation fails
    func createSkill(name: String, difficulty: String, sectionName: String?) throws -> Skill
    
    /// Fetches skills for a specific routine or all skills
    /// - Parameter routine: Optional routine to filter skills by
    /// - Returns: Array of matching skills
    /// - Throws: `DataServiceError.fetchFailed` if fetch operation fails
    func fetchSkills(for routine: Routine?) throws -> [Skill]
    
    /// Updates an existing skill's properties
    /// - Parameters:
    ///   - skill: The skill to update
    ///   - name: Optional new name (must not be empty if provided)
    ///   - difficulty: Optional new difficulty (must be from predefined set if provided)
    ///   - sectionName: Optional new section name
    /// - Throws: `DataServiceError.invalidParameter` if name is empty or difficulty is invalid
    /// - Throws: `DataServiceError.saveFailed` if update operation fails
    func updateSkill(_ skill: Skill, name: String?, difficulty: String?, sectionName: String?) throws
    
    /// Deletes a skill and all associated data
    /// - Parameter skill: The skill to delete
    /// - Throws: `DataServiceError.saveFailed` if deletion fails
    func deleteSkill(_ skill: Skill) throws
    
    /// Assigns a skill to an athlete
    /// - Parameters:
    ///   - skill: The skill to assign
    ///   - athlete: The athlete to assign the skill to
    /// - Throws: `DataServiceError.saveFailed` if assignment fails
    func assignSkill(_ skill: Skill, to athlete: Athlete) throws
    
    /// Removes a skill assignment from an athlete
    /// - Parameters:
    ///   - skill: The skill to unassign
    ///   - athlete: The athlete to remove the skill from
    /// - Throws: `DataServiceError.saveFailed` if unassignment fails
    func unassignSkill(_ skill: Skill, from athlete: Athlete) throws
}

// MARK: - Practice Session Service Protocol

/// Service protocol for practice session management operations
/// Handles creation, modification, and performance tracking for practice sessions
protocol PracticeSessionServiceProtocol: DataServiceProtocol {
    /// Creates a new practice session for a team
    /// - Parameters:
    ///   - team: The team the session belongs to
    ///   - date: The date of the practice session
    /// - Returns: The newly created practice session
    /// - Throws: `DataServiceError.entityCreationFailed` if session creation fails
    func createPracticeSession(for team: Team, date: Date) throws -> PracticeSession
    
    /// Fetches all practice sessions for a specific team
    /// - Parameter team: The team to fetch sessions for
    /// - Returns: Array of practice sessions
    /// - Throws: `DataServiceError.fetchFailed` if fetch operation fails
    func fetchPracticeSessions(for team: Team) throws -> [PracticeSession]
    
    /// Updates an existing practice session's properties
    /// - Parameters:
    ///   - session: The session to update
    ///   - date: Optional new date
    /// - Throws: `DataServiceError.saveFailed` if update operation fails
    func updatePracticeSession(_ session: PracticeSession, date: Date?) throws
    
    /// Deletes a practice session and all associated performance data
    /// - Parameter session: The session to delete
    /// - Throws: `DataServiceError.saveFailed` if deletion fails
    func deletePracticeSession(_ session: PracticeSession) throws
    
    /// Records a skill performance during a practice session
    /// - Parameters:
    ///   - session: The practice session
    ///   - skill: The skill performed
    ///   - athlete: The athlete who performed the skill
    ///   - status: The performance status (hit, miss, etc.)
    ///   - deduction: The deduction value for the performance (must be >= 0)
    ///   - notes: Optional notes about the performance
    /// - Returns: The recorded skill performance
    /// - Throws: `DataServiceError.invalidParameter` if deduction is negative
    /// - Throws: `DataServiceError.entityCreationFailed` if performance recording fails
    func recordPerformance(session: PracticeSession, skill: Skill, athlete: Athlete, status: String, deduction: Double, notes: String?) throws -> SkillPerformance
}

// MARK: - Analytics Service Protocol

/// Service protocol for analytics and performance analysis operations
/// Provides comprehensive analytics for athletes, teams, and practice sessions
/// Inherits from AsyncDataServiceProtocol to support background analytics processing
protocol AnalyticsServiceProtocol: AsyncDataServiceProtocol {
    /// Generates a comprehensive performance profile for an athlete
    /// - Parameter athlete: The athlete to analyze
    /// - Returns: Detailed performance profile, or nil if insufficient data
    /// - Throws: `DataServiceError.fetchFailed` if analysis fails
    /// - Note: This method performs intensive calculations on a background thread
    ///         and should be called from an async context
    func generatePerformanceProfile(for athlete: Athlete) async throws -> AthletePerformanceProfile?
    
    /// Calculates team rankings based on performance metrics
    /// - Parameter team: The team to rank athletes for
    /// - Returns: Array of athlete rankings sorted by performance
    /// - Throws: `DataServiceError.fetchFailed` if ranking calculation fails
    /// - Note: This method performs intensive calculations on a background thread
    ///         and should be called from an async context
    func calculateTeamRankings(for team: Team) async throws -> [AthleteRanking]
    
    /// Generates analytics for a specific practice session
    /// - Parameter session: The practice session to analyze
    /// - Returns: Comprehensive analytics data for the session
    /// - Throws: `DataServiceError.fetchFailed` if analytics generation fails
    /// - Note: This method performs intensive calculations on a background thread
    ///         and should be called from an async context
    func generatePracticeAnalytics(for session: PracticeSession) async throws -> PracticeAnalytics.Totals
}

// MARK: - Scoring Service Protocol

/// Service protocol for routine scoring and compliance operations
/// Handles score calculations, guidance generation, and compliance validation
protocol ScoringServiceProtocol: DataServiceProtocol {
    /// Calculates the total routine score for a team
    /// - Parameter team: The team to calculate the score for
    /// - Returns: Complete routine score breakdown, or nil if incomplete routine
    /// - Throws: `DataServiceError.fetchFailed` if score calculation fails
    func calculateRoutineScore(for team: Team) throws -> RoutineScore?
    
    /// Generates scoring guidance and recommendations for a team
    /// - Parameter team: The team to generate guidance for
    /// - Returns: Array of scoring guidance items
    /// - Throws: `DataServiceError.fetchFailed` if guidance generation fails
    func generateScoringGuidance(for team: Team) throws -> [ScoringGuidance]
    
    /// Validates routine compliance with competition rules
    /// - Parameter team: The team to validate
    /// - Returns: Array of compliance issues found
    /// - Throws: `DataServiceError.fetchFailed` if validation fails
    func validateRoutineCompliance(for team: Team) throws -> [ComplianceIssue]
}
//
//  DataServiceProtocol.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//
