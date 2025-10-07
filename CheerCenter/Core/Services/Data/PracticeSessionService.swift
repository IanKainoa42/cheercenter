import Foundation
import CoreData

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
        return try createPracticeSession(for: team, date: date, focus: nil, notes: nil)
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
    
    func fetchPracticeSessions(for team: Team) throws -> [PracticeSession] {
        let request: NSFetchRequest<PracticeSession> = PracticeSession.fetchRequest()
        request.predicate = NSPredicate(format: "team == %@", team)
        request.sortDescriptors = [NSSortDescriptor(keyPath: \PracticeSession.date, ascending: false)]
        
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
