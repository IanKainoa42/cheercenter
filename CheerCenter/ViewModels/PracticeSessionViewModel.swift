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
        await performCoreDataOperationAndSave(
            operation: { backgroundContext in
                guard let teamInContext = backgroundContext.object(with: team.objectID) as? Team else {
                    throw NSError(domain: "SessionCreation", code: 1, userInfo: [NSLocalizedDescriptionKey: "Unable to resolve team context"])
                }

                let session = PracticeSession(context: backgroundContext)
                session.id = UUID()
                session.date = self.sessionDate

                let trimmedFocus = self.focus.trimmingCharacters(in: .whitespacesAndNewlines)
                if !trimmedFocus.isEmpty {
                    session.focus = trimmedFocus
                }

                let trimmedNotes = self.notes.trimmingCharacters(in: .whitespacesAndNewlines)
                if !trimmedNotes.isEmpty {
                    session.notes = trimmedNotes
                }

                session.team = teamInContext
                session.routine = teamInContext.routine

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
