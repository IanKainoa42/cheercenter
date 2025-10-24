import CoreData
import SwiftUI

struct PracticeTrackerSessionsSection: View {
    let sessions: [PracticeSession]
    let onSessionSelected: (PracticeSession) -> Void
    let onDeleteSession: (PracticeSession) -> Void
    let onAddSession: () -> Void
    
    var body: some View {
        Group {
            if sessions.isEmpty {
                emptyStateView
            } else {
                sessionsListView
            }
        }
    }
    
    // MARK: - Subviews
    
    private var emptyStateView: some View {
        EmptyStateView(
            systemImage: "chart.line.uptrend.xyaxis",
            title: "No run-thrus logged",
            message: "Track run-throughs to spot weak skills early.",
            actionTitle: "Add Run-thru"
        ) {
            onAddSession()
        }
        .listRowInsets(EdgeInsets())
        .listRowBackground(Color.clear)
    }
    
    private var sessionsListView: some View {
        ForEach(sessions, id: \.objectID) { session in
            sessionRow(session)
        }
    }
    
    private func sessionRow(_ session: PracticeSession) -> some View {
        Button {
            onSessionSelected(session)
        } label: {
            PracticeSessionRow(session: session)
        }
        .buttonStyle(.plain)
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

// MARK: - Preview

#Preview {
    let context = PersistenceController.preview.container.viewContext
    let session1 = PracticeSession(context: context)
    session1.date = Date()
    session1.focus = "Working on standing tucks"
    
    let session2 = PracticeSession(context: context)
    session2.date = Date().addingTimeInterval(-86_400)
    session2.focus = "Pyramid practice"
    
    return PracticeTrackerSessionsSection( // Pass sessions and closures
        sessions: [session1, session2],
        onSessionSelected: { _ in },
        onDeleteSession: { _ in },
        onAddSession: { }
    )
    .environment(\.managedObjectContext, context)
    .padding()
}
