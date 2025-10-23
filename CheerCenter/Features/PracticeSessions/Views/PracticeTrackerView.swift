import CoreData
import SwiftUI

struct PracticeTrackerView: View {
    let team: Team
    let onSwitchTeam: (() -> Void)?
    @FetchRequest private var sessions: FetchedResults<PracticeSession>
    @State private var showingFetchErrorAlert = false
    @State private var fetchErrorMessage: String?
    // Unify ViewModels into a single source of truth for this view.
    @StateObject private var viewModel = PracticeTrackerViewModel()

    init(team: Team, onSwitchTeam: (() -> Void)? = nil) {
        self.team = team
        self.onSwitchTeam = onSwitchTeam
        _sessions = CoreDataRequestBuilder.createPracticeSessionFetchRequest(for: team)
    }

    var body: some View {
        NavigationStack {
            practiceTrackerList
                .listStyle(.insetGrouped)
                .navigationTitle("Run-thrus")
                .toolbar {
                    practiceTrackerToolbar
                }
                .sheet(isPresented: $viewModel.showingAddSession) {
                    AddPracticeSessionView(team: team, viewModel: viewModel)
                }
                .sheet(isPresented: $viewModel.showingSessionDetail) {
                    sessionDetailSheet
                }
                .modifier(PracticeTrackerAlerts(viewModel: viewModel, showingFetchErrorAlert: $showingFetchErrorAlert, fetchErrorMessage: $fetchErrorMessage))
                .modifier(PracticeTrackerLifecycle(viewModel: viewModel, team: team, sessionCount: sessions.count, onNewSessionCreated: handleNewSessionCreated))
        }
    }
    
    // MARK: - List Content
    
    private var practiceTrackerList: some View {
        List {
            if !sessions.isEmpty {
                SwiftUI.Section {
                    // Pass individual parameters to the subview.
                    let overviewData = viewModel.overviewData(sessionCount: sessions.count)
                    PracticeTrackerOverviewSection(
                        isCalculating: $viewModel.isCalculating,
                        totals: overviewData.totals,
                        sessionCount: overviewData.sessionCount,
                        topSkillIssues: overviewData.topSkillIssues,
                        athleteLoads: overviewData.athleteLoads
                    )
                } header: {
                    Text("Overview")
                }
            }
            SwiftUI.Section {
                PracticeTrackerSessionsSection(
                    sessions: Array(sessions),
                    onSessionSelected: handleSessionSelected,
                    onDeleteSession: handleDeleteSession,
                    onAddSession: handleAddSession
                )
            } header: {
                Text("Run-thru History")
            }
        }
    }
    
    // MARK: - Toolbar Content
    
    @ToolbarContentBuilder
    private var practiceTrackerToolbar: some ToolbarContent {
        if let onSwitchTeam {
            ToolbarItem(placement: .navigationBarLeading) {
                Button {
                    onSwitchTeam()
                } label: {
                    Label("Switch Team", systemImage: "arrow.uturn.backward")
                }
            }
        }
        ToolbarItem(placement: .navigationBarTrailing) {
            Button {
                viewModel.prepareForNewSession()
            } label: {
                Label("Add Run-thru", systemImage: "plus")
            }
        }
    }
    
    // MARK: - Sheet Content
    
    @ViewBuilder
    private var sessionDetailSheet: some View {
        if let session = viewModel.selectedSession {
            PracticeSessionDetailView(session: session)
        } else {
            Text("No session selected")
                .font(.headline)
        }
    }
}

// MARK: - View Modifiers

struct PracticeTrackerAlerts: ViewModifier {
    @ObservedObject var viewModel: PracticeTrackerViewModel
    @Binding var showingFetchErrorAlert: Bool
    @Binding var fetchErrorMessage: String?
    
    func body(content: Content) -> some View {
        content
            .alert("An Error Occurred", isPresented: .init(get: { viewModel.errorMessage != nil }, set: { _ in viewModel.clearError() }), actions: {
                Button("OK") { viewModel.clearError() }
            }, message: {
                Text(viewModel.errorMessage ?? "Sorry, something went wrong.")
            })
            .alert("Delete this session?", isPresented: $viewModel.showingDeleteAlert) {
                Button("Delete", role: .destructive) {
                    Task { await handleConfirmDelete() }
                }
                Button("Cancel", role: .cancel) {
                    viewModel.sessionPendingDeletion = nil
                }
            }
            .alert("Error", isPresented: $showingFetchErrorAlert) {
                Button("OK") {
                    fetchErrorMessage = nil
                }
            } message: {
                Text(fetchErrorMessage ?? "An unexpected error occurred.")
            }
    }
    
    private func handleConfirmDelete() async {
        if let pending = viewModel.sessionPendingDeletion {
            await viewModel.deleteSession(pending) // This is fine as it's a short-lived task
            await MainActor.run {
                viewModel.sessionPendingDeletion = nil
            }
        }
    }
}

struct PracticeTrackerLifecycle: ViewModifier {
    let viewModel: PracticeTrackerViewModel
    let team: Team
    let sessionCount: Int
    let onNewSessionCreated: () -> Void
    
    func body(content: Content) -> some View {
        content
            .onChange(of: viewModel.lastCreatedSessionID) { _ in
                onNewSessionCreated()
            }
            .onAppear {
                // Manually invoke once on appear to match the iOS 17 `.initial` behavior
                if viewModel.lastCreatedSessionID != nil {
                    onNewSessionCreated()
                }
            }
            .task(id: sessionCount) {
                // This runs on appear and whenever sessionCount changes.
                // No [weak self] needed here as .task automatically handles cancellation
                // when the view disappears.
                await viewModel.updateAnalyticsIfNeeded() 
            }
            .onDisappear {
                viewModel.cancelAnalytics()
            }
            .onAppear {
                viewModel.setTeam(team)
            }
    }
}

// MARK: - Preview

#Preview {
    let context = PersistenceController.preview.container.viewContext
    let team = Team(context: context)
    team.id = UUID()
    team.name = "Sample Team"
    team.level = 1
    team.createdDate = Date()
    
    return PracticeTrackerView(team: team)
        .environment(\.managedObjectContext, context)
}

// MARK: - Action Handlers
private extension PracticeTrackerView {
    func handleSessionSelected(_ session: PracticeSession) {
        viewModel.selectedSession = session
        viewModel.showingSessionDetail = true
    }
    
    func handleDeleteSession(_ session: PracticeSession) {
        viewModel.sessionPendingDeletion = session
        viewModel.showingDeleteAlert = true
    }
    
    func handleAddSession() {
        viewModel.prepareForNewSession()
    }
    
    func handleNewSessionCreated() {
        guard let objectID = viewModel.lastCreatedSessionID else { return }
        do {
            if let session = try viewModel.context.existingObject(with: objectID) as? PracticeSession {
                viewModel.selectedSession = session
                viewModel.showingSessionDetail = true
            }
        } catch {
            // Present a user-facing alert on failure.
            fetchErrorMessage = "Failed to load the new session. Please try opening it from the list. Error: \(error.localizedDescription)"
            showingFetchErrorAlert = true
        }
    }
}

