import CoreData
import Foundation

/// Concrete implementation of PracticeSessionServiceProtocol
/// Provides practice session management functionality with proper error handling and Core Data integration
final class PracticeSessionService: PracticeSessionServiceProtocol {
    let context: NSManagedObjectContext
    
    init(context: NSManagedObjectContext) {
        self.context = context
    }
    
    // MARK: - DataServiceProtocol Implementation
    
    func save() throws {
        guard context.hasChanges else { return }
        try context.save()
    }
    
    func rollback() {
        context.rollback()
    }
    
    func refresh<T: NSManagedObject>(_ object: T) {
        context.refresh(object, mergeChanges: false)
    }
    
    // MARK: - PracticeSessionServiceProtocol Implementation
    
    func createPracticeSession(for team: Team, date: Date) throws -> PracticeSession {
        try createPracticeSession(for: team, date: date, focus: nil, notes: nil)
    }
    
    func createPracticeSession(for team: Team, date: Date, focus: String?, notes: String?) throws -> PracticeSession {
        let session = PracticeSession(context: context)
        session.id = UUID()
        session.date = date
        session.focus = focus
        session.notes = notes
        session.team = team
        
        try save()
        return session
    }
    
    /// Creates a practice session along with multiple skill performances in a single operation.
    /// - Parameters:
    ///   - team: The team associated with the session.
    ///   - date: The date of the session.
    ///   - focus: Optional focus string.
    ///   - notes: Optional notes string.
    ///   - performances: Array of performance data to create records from.
    ///   - saveChanges: Whether to save the context immediately (default: true).
    /// - Returns: The created PracticeSession.
    func createSessionWithPerformances(
        for team: Team,
        date: Date,
        focus: String?,
        notes: String?,
        performances: [SkillPerformanceData],
        saveChanges: Bool = true
    ) throws -> PracticeSession {
        // Ensure team exists in current context
        guard let teamInContext = context.object(with: team.objectID) as? Team else {
             throw NSError(domain: "PracticeSessionService", code: 1_001, userInfo: [NSLocalizedDescriptionKey: "Team context resolution failed"])
        }

        let session = PracticeSession(context: context)
        session.id = UUID()
        session.date = date
        session.focus = focus
        session.notes = notes
        session.team = teamInContext
        session.routine = teamInContext.routine

        // Create performances
        for data in performances {
            // Validation
             guard data.deduction >= 0 else {
                throw NSError(domain: "PracticeSessionService", code: 1_002, userInfo: [NSLocalizedDescriptionKey: "Invalid deduction value: \(data.deduction)"])
            }

            // Ensure skill exists in current context
            guard let skillInContext = context.object(with: data.skill.objectID) as? Skill else {
                 throw NSError(domain: "PracticeSessionService", code: 1_003, userInfo: [NSLocalizedDescriptionKey: "Skill context resolution failed"])
            }

            let performance = SkillPerformance(context: context)
            performance.id = UUID()
            performance.status = data.status.rawValue
            performance.deductionValue = data.deduction
            performance.notes = data.notes
            performance.session = session
            performance.skill = skillInContext

            // Snapshots - safe to read from objects in current context
            // Note: Use value(forKey:) if properties are not generated/accessible directly,
            // but standard Core Data generation usually provides them.
            // Using KVC for safety as seen in other parts of the codebase, or direct access if known safe.
            // Since we fetched skillInContext, direct access to .name is safe if the class is generated.
            performance.skillNameSnapshot = skillInContext.name

            if let athlete = data.athlete {
                if let athleteInContext = context.object(with: athlete.objectID) as? Athlete {
                    performance.athlete = athleteInContext
                    performance.athleteNameSnapshot = athleteInContext.name
                }
            }

            if let group = data.stuntGroup {
                if let groupInContext = context.object(with: group.objectID) as? StuntGroup {
                    performance.stuntGroup = groupInContext
                }
            }
        }

        if saveChanges {
            try save()
        }

        return session
    }

    func fetchPracticeSessions(for team: Team) throws -> [PracticeSession] {
        let request: NSFetchRequest<PracticeSession> = PracticeSession.fetchRequest()
        request.predicate = NSPredicate(format: "team == %@", team)
        request.sortDescriptors = [NSSortDescriptor(key: "date", ascending: false)]
        
        return try context.fetch(request)
    }
    
    func updatePracticeSession(_ session: PracticeSession, date: Date?) throws {
        if let date = date {
            session.date = date
        }
        try save()
    }
    
    func updatePracticeSession(_ session: PracticeSession, date: Date?, focus: String?, notes: String?) throws {
        if let date = date {
            session.date = date
        }
        if let focus = focus {
            session.focus = focus
        }
        if let notes = notes {
            session.notes = notes
        }
        
        try save()
    }
    
    func deletePracticeSession(_ session: PracticeSession) throws {
        context.delete(session)
        try save()
    }
    
    func recordPerformance(session: PracticeSession, skill: Skill, athlete: Athlete, status: String, deduction: Double, notes: String?) throws -> SkillPerformance {
        let performance = SkillPerformance(context: context)
        performance.id = UUID()
        performance.status = status
        performance.deductionValue = deduction
        performance.notes = notes
        performance.skillNameSnapshot = skill.name
        performance.athleteNameSnapshot = athlete.name
        performance.session = session
        performance.skill = skill
        performance.athlete = athlete
        
        try save()
        return performance
    }
}
