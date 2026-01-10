import CoreData
import SwiftUI

struct PracticeTrackerView: View {
    @State private var showingFetchErrorAlert = false
    @State private var fetchErrorMessage: String?
    // Unify ViewModels into a single source of truth for this view.
    @EnvironmentObject private var practiceTrackerViewModel: PracticeTrackerViewModel

    // FetchRequest for sessions
    @FetchRequest
    private var sessions: FetchedResults<PracticeSession>

    init() {
        guard !TestConfig.isRunningTests else {
            self._sessions = FetchRequest(
                sortDescriptors: [],
                predicate: NSPredicate(value: false)
            )
            return
        }
        self._sessions = FetchRequest(
            sortDescriptors: [NSSortDescriptor(keyPath: \PracticeSession.date, ascending: false)],
            animation: .default
        )
    }

    private struct SessionGroup: Identifiable {
        let id = UUID()
        let date: Date
        let sessions: [PracticeSession]
    }

    private var groupedSessions: [SessionGroup] {
        let filteredSessions = sessions.filter { $0.team == practiceTrackerViewModel.team }
        let grouped = Dictionary(grouping: filteredSessions) { session in
            Calendar.current.startOfDay(for: session.date ?? Date())
        }
        return grouped.map { SessionGroup(date: $0.key, sessions: $0.value) }
            .sorted { $0.date > $1.date }
    }

    var body: some View {
        // Wrap in Group to ensure navigationDestination is outside the List lazy container
        Group {
            practiceTrackerList
                .listStyle(.insetGrouped)
        }
        .navigationTitle("Run-thrus")
        .toolbar {
            practiceTrackerToolbar
        }
        .navigationDestination(for: PracticeSession.self) { session in
            PracticeSessionDetailView(session: session)
                .environmentObject(practiceTrackerViewModel)
        }
        .sheet(isPresented: $practiceTrackerViewModel.showingAddSession) {
            AddPracticeSessionView(viewModel: practiceTrackerViewModel)
        }
        .modifier(PracticeTrackerAlerts())
    }

    @Environment(\.managedObjectContext) private var viewContext

    // MARK: - List Content

    private var practiceTrackerList: some View {
        List {
            if let overviewData = practiceTrackerViewModel.overviewData, !sessions.isEmpty {
                SwiftUI.Section {
                    PracticeTrackerOverviewSection(
                        isCalculating: practiceTrackerViewModel.isCalculating,
                        totals: overviewData.totals,
                        sessionCount: overviewData.sessionCount,
                        topSkillIssues: overviewData.topSkillIssues,
                        athleteLoads: overviewData.athleteLoads
                    )
                } header: {
                    Text("Overview")
                }
            }

            if groupedSessions.isEmpty {
                SwiftUI.Section {
                    VStack(spacing: AppConfiguration.UI.mediumPadding) {
                        Image(systemName: "chart.bar.doc.horizontal")
                            .font(.system(size: 48))
                            .foregroundColor(.secondary)
                        Text("No Run-thrus Yet")
                            .font(.title2)
                            .fontWeight(.semibold)
                        Text("Tap the + button to log your first run-thru")
                            .font(.body)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, AppConfiguration.UI.largePadding * 1.67)
                }
            } else {
                ForEach(groupedSessions, id: \.date) { group in
                    SwiftUI.Section(header: Text(group.date, style: .date)) {
                        PracticeTrackerSessionsSection(
                            sessions: group.sessions,
                            onSessionSelected: { session in
                                // NavigationLink handles selection now
                            },
                            onDeleteSession: { session in
                                practiceTrackerViewModel.sessionPendingDeletion = session
                                practiceTrackerViewModel.showingDeleteAlert = true
                            },
                            onAddSession: {
                                practiceTrackerViewModel.prepareForNewSession()
                            }
                        )
                    }
                }
            }
        }
        .refreshable {
            await refreshPracticeSessions()
        }
    }

    @MainActor
    private func refreshPracticeSessions() async {
        // Refresh Core Data context to pick up any external changes
        viewContext.refreshAllObjects()
        // The view model will automatically update when the FetchRequest detects changes
    }

    // MARK: - Toolbar Content

    @ToolbarContentBuilder
    private var practiceTrackerToolbar: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Button {
                practiceTrackerViewModel.prepareForNewSession()
            } label: {
                Label("Add Run-thru", systemImage: "plus")
            }
        }
    }
}

// MARK: - View Modifiers

struct PracticeTrackerAlerts: ViewModifier {
    @EnvironmentObject private var practiceTrackerViewModel: PracticeTrackerViewModel

    func body(content: Content) -> some View {
        content
            .alert(
                "An Error Occurred",
                isPresented: .init(
                    get: { practiceTrackerViewModel.viewState.error != nil },
                    set: { _ in practiceTrackerViewModel.viewState.clearError() }),
                actions: {
                    Button("OK") { practiceTrackerViewModel.viewState.clearError() }
                },
                message: {
                    Text(
                        practiceTrackerViewModel.viewState.error?.localizedDescription
                            ?? "Sorry, something went wrong.")
                }
            )
            .alert(
                "Delete this session?", isPresented: $practiceTrackerViewModel.showingDeleteAlert
            ) {
                Button("Delete", role: .destructive) {
                    Task { await handleConfirmDelete() }
                }
                Button("Cancel", role: .cancel) {
                    practiceTrackerViewModel.sessionPendingDeletion = nil
                }
            }
    }

    private func handleConfirmDelete() async {
        if let pending = practiceTrackerViewModel.sessionPendingDeletion {
            do {
                try await practiceTrackerViewModel.deleteSession(pending)
            } catch {
                practiceTrackerViewModel.viewState.setError(
                    PracticeSessionError.saveFailed(
                        "Failed to delete session: \(error.localizedDescription)"))
            }
            await MainActor.run {
                practiceTrackerViewModel.sessionPendingDeletion = nil
            }
        }
    }
}

// MARK: - Preview

#Preview {
    PracticeTrackerView()
        .environmentObject(
            PracticeTrackerViewModel(
                coreDataService: BaseCoreDataService(
                    context: PersistenceController.preview.container.viewContext)))
}
