import CoreData
import SwiftUI

struct PracticeTrackerSessionsSection: View {
    let sessions: [PracticeSession]
    let onSessionSelected: (PracticeSession) -> Void
    let onDeleteSession: (PracticeSession) -> Void
    let onAddSession: () -> Void
    
    var body: some View {
        sessionsListView
    }
    
    // MARK: - Subviews
    
    private var sessionsListView: some View {
        ForEach(sessions, id: \.objectID) { session in
            sessionRow(session)
        }
    }
    
    private func sessionRow(_ session: PracticeSession) -> some View {
        NavigationLink(value: session) {
            PracticeSessionRow(session: session)
        }
        .listRowSeparator(.visible)
        .swipeActions(edge: .trailing) {
            deleteButton(for: session)
        }
    }
    
    private func deleteButton(for session: PracticeSession) -> some View {
        Button(role: .destructive) {
            onDeleteSession(session)
        } label: {
            Label("Delete", systemImage: "trash")
        }
    }
}
