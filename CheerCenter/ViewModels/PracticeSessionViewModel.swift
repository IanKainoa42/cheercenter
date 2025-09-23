import CoreData
import Foundation

@MainActor
final class PracticeSessionViewModel: BaseViewModelImpl {
    @Published var showingAddSession = false
    @Published var sessionDate = Date()
    @Published var focus = ""
    @Published var notes = ""
    @Published var lastCreatedSessionID: NSManagedObjectID?

    func prepareForNewSession(defaultFocus: String? = nil) {
        sessionDate = Date()
        focus = defaultFocus ?? ""
        notes = ""
        clearError()
        showingAddSession = true
    }

    func createSession(for team: Team, context: NSManagedObjectContext) async {
        await createSession(
            for: team,
            context: context,
            sessionDate: sessionDate,
            focus: focus,
            notes: notes,
            skillPerformances: []
        )
    }
    
    func createSession(
        for team: Team, 
        context: NSManagedObjectContext,
        sessionDate: Date,
        focus: String,
        notes: String,
        skillPerformances: [SkillPerformanceData]
    ) async {
        await performCoreDataOperationAndSave(
            operation: { backgroundContext in
                guard let teamInContext = backgroundContext.object(with: team.objectID) as? Team else {
                    throw NSError(domain: "SessionCreation", code: 1, userInfo: [NSLocalizedDescriptionKey: "Unable to resolve team context"])
                }

                let session = PracticeSession(context: backgroundContext)
                session.id = UUID()
                session.date = sessionDate

                let trimmedFocus = focus.trimmingCharacters(in: .whitespacesAndNewlines)
                if !trimmedFocus.isEmpty {
                    session.focus = trimmedFocus
                }

                let trimmedNotes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
                if !trimmedNotes.isEmpty {
                    session.notes = trimmedNotes
                }

                session.team = teamInContext
                session.routine = teamInContext.routine

                // Create skill performance records
                for performanceData in skillPerformances {
                    // Only create records for non-hit performances or when there's an athlete assigned
                    if performanceData.status != .hit || performanceData.athlete != nil {
                        let skillPerformance = SkillPerformance(context: backgroundContext)
                        skillPerformance.id = UUID()
                        skillPerformance.status = performanceData.status.rawValue
                        skillPerformance.deductionValue = performanceData.deduction
                        skillPerformance.notes = performanceData.notes
                        skillPerformance.skill = backgroundContext.object(with: performanceData.skill.objectID) as? Skill
                        skillPerformance.athlete = performanceData.athlete != nil ? 
                            backgroundContext.object(with: performanceData.athlete!.objectID) as? Athlete : nil
                        skillPerformance.skillNameSnapshot = performanceData.skill.name
                        skillPerformance.athleteNameSnapshot = performanceData.athlete?.name
                        skillPerformance.session = session
                    }
                }

                return session
            },
            onSuccess: { session in
                self.lastCreatedSessionID = session.objectID
                self.resetForm()
            }
        )
    }

    func deleteSession(_ session: PracticeSession, context: NSManagedObjectContext) async {
        await performCoreDataOperationAndSave(
            operation: { backgroundContext in
                let sessionInContext = backgroundContext.object(with: session.objectID)
                backgroundContext.delete(sessionInContext)
                return ()
            }
        )
    }

    override func resetForm() {
        super.resetForm()
        sessionDate = Date()
        focus = ""
        notes = ""
        showingAddSession = false
    }
}
