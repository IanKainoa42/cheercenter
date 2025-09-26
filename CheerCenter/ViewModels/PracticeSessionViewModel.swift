import CoreData
import Foundation

@MainActor
final class PracticeSessionViewModel: ObservableObject {
    @Published var showingAddSession = false
    @Published var sessionDate = Date()
    @Published var focus = ""
    @Published var notes = ""
    @Published var isSaving = false
    @Published var errorMessage: String?
    @Published var lastCreatedSessionID: NSManagedObjectID?

    func prepareForNewSession(defaultFocus: String? = nil) {
        sessionDate = Date()
        focus = defaultFocus ?? ""
        notes = ""
        errorMessage = nil
        showingAddSession = true
    }

    func createSession(for team: Team, context: NSManagedObjectContext) {
        isSaving = true
        errorMessage = nil

        defer { isSaving = false }

        do {
            guard let teamInContext = context.object(with: team.objectID) as? Team else {
                errorMessage = "Unable to resolve team context"
                return
            }

            let session = PracticeSession(context: context)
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

            try context.save()
            lastCreatedSessionID = session.objectID
            resetForm()
        } catch {
            errorMessage = "Failed to save session: \(error.localizedDescription)"
        }
    }

    func deleteSession(_ session: PracticeSession, context: NSManagedObjectContext) {
        context.delete(session)
        do {
            try context.save()
        } catch {
            errorMessage = "Failed to delete session: \(error.localizedDescription)"
        }
    }

    func resetForm() {
        sessionDate = Date()
        focus = ""
        notes = ""
        errorMessage = nil
        showingAddSession = false
    }
}
