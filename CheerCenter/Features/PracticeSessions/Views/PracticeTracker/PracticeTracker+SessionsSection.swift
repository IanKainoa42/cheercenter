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
