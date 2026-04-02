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
        .accessibilityLabel("Practice session, \(session.date.map { PracticeTrackerSessionsSection.rowDateFormatter.string(from: $0) } ?? "unknown date")")
        .accessibilityHint("Views practice session details")
        .listRowSeparator(.visible)
        .swipeActions(edge: .trailing) {
            deleteButton(for: session)
        }
    }

    private static let rowDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter
    }()

    private func deleteButton(for session: PracticeSession) -> some View {
        Button(role: .destructive) {
            onDeleteSession(session)
        } label: {
            Label("Delete", systemImage: "trash")
        }
        .accessibilityHint("Swipe to delete this practice session")
    }
}
