import Foundation
import CoreData

// MARK: - Missing Types

struct AthleteRanking: Identifiable {
    let id = UUID()
    let athlete: Athlete
    let rank: Int
    let metric: String
    let value: Double
}

struct ComplianceIssue: Identifiable {
    let id = UUID()
    let issue: String
    let severity: ComplianceSeverity
    let suggestion: String
}

enum ComplianceSeverity {
    case low
    case medium
    case high
    case critical
}

// MARK: - Core Data Service Protocol
protocol DataServiceProtocol: AnyObject {
    var context: NSManagedObjectContext { get }
    
    func save() throws
    func rollback()
    func refresh<T: NSManagedObject>(_ object: T)
}

// MARK: - CRUD Operations Protocol
protocol CRUDServiceProtocol: DataServiceProtocol {
    associatedtype EntityType: NSManagedObject
    
    func create() -> EntityType
    func fetch(predicate: NSPredicate?, sortDescriptors: [NSSortDescriptor]?) throws -> [EntityType]
    func fetchFirst(predicate: NSPredicate?) throws -> EntityType?
    func delete(_ entity: EntityType) throws
    func deleteAll(predicate: NSPredicate?) throws
}

// MARK: - Team Service Protocol
protocol TeamServiceProtocol: DataServiceProtocol {
    func createTeam(name: String, level: Int16, division: String?) throws -> Team
    func fetchTeams() throws -> [Team]
    func updateTeam(_ team: Team, name: String?, level: Int16?, division: String?) throws
    func deleteTeam(_ team: Team) throws
    func addAthlete(to team: Team, name: String) throws -> Athlete
    func removeAthlete(_ athlete: Athlete, from team: Team) throws
}

// MARK: - Skill Service Protocol
protocol SkillServiceProtocol: DataServiceProtocol {
    func createSkill(name: String, difficulty: String, sectionName: String?) throws -> Skill
    func fetchSkills(for routine: Routine?) throws -> [Skill]
    func updateSkill(_ skill: Skill, name: String?, difficulty: String?, sectionName: String?) throws
    func deleteSkill(_ skill: Skill) throws
    func assignSkill(_ skill: Skill, to athlete: Athlete) throws
    func unassignSkill(_ skill: Skill, from athlete: Athlete) throws
}

// MARK: - Practice Session Service Protocol
protocol PracticeSessionServiceProtocol: DataServiceProtocol {
    func createPracticeSession(for team: Team, date: Date, focus: String?, notes: String?) throws -> PracticeSession
    func fetchPracticeSessions(for team: Team) throws -> [PracticeSession]
    func updatePracticeSession(_ session: PracticeSession, date: Date?, focus: String?, notes: String?) throws
    func deletePracticeSession(_ session: PracticeSession) throws
    func recordPerformance(session: PracticeSession, skill: Skill, athlete: Athlete, status: String, deduction: Double, notes: String?) throws -> SkillPerformance
}

// MARK: - Analytics Service Protocol
protocol AnalyticsServiceProtocol: DataServiceProtocol {
    func generatePerformanceProfile(for athlete: Athlete) async -> AthletePerformanceProfile?
    func calculateTeamRankings(for team: Team) async -> [AthleteRanking]
    func generatePracticeAnalytics(for session: PracticeSession) -> PracticeAnalytics
}

// MARK: - Scoring Service Protocol
protocol ScoringServiceProtocol: DataServiceProtocol {
    func calculateRoutineScore(for team: Team) -> RoutineScore?
    func generateScoringGuidance(for team: Team) -> [ScoringGuidance]
    func validateRoutineCompliance(for team: Team) -> [ComplianceIssue]
}

// MARK: - Cache Service Protocol
protocol CacheServiceProtocol: AnyObject {
    func cache<T: Codable>(_ object: T, forKey key: String, expiration: TimeInterval?)
    func retrieve<T: Codable>(_ type: T.Type, forKey key: String) -> T?
    func remove(forKey key: String)
    func clearAll()
    func clearExpired()
}

// MARK: - Background Task Protocol
protocol BackgroundTaskProtocol: AnyObject {
    func performInBackground<T>(_ operation: @escaping () throws -> T) async throws -> T
    func performWithBackgroundContext<T>(_ operation: @escaping (NSManagedObjectContext) throws -> T) async throws -> T
}

// MARK: - Validation Protocol
protocol ValidationProtocol {
    associatedtype ValidationType
    func validate(_ object: ValidationType) -> ValidationResult
}

// MARK: - Validation Result
struct ValidationResult {
    let isValid: Bool
    let errors: [ValidationError]
    
    init(isValid: Bool, errors: [ValidationError] = []) {
        self.isValid = isValid
        self.errors = errors
    }
}

struct ValidationError {
    let field: String
    let message: String
    let severity: ValidationSeverity
}

enum ValidationSeverity {
    case error
    case warning
    case info
}

// MARK: - Repository Pattern Protocol
protocol RepositoryProtocol {
    associatedtype EntityType: NSManagedObject
    
    func findAll() throws -> [EntityType]
    func findById(_ id: UUID) throws -> EntityType?
    func findByPredicate(_ predicate: NSPredicate) throws -> [EntityType]
    func save(_ entity: EntityType) throws
    func delete(_ entity: EntityType) throws
    func deleteById(_ id: UUID) throws
}

// MARK: - Unit of Work Pattern Protocol
protocol UnitOfWorkProtocol: AnyObject {
    func beginTransaction()
    func commit() throws
    func rollback()
    func save() throws
}
