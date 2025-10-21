import CoreData
import Foundation
import SwiftUI

struct PracticeTrackerView: View {
    let team: Team
    let onSwitchTeam: (() -> Void)?
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject var practiceSessionViewModel: PracticeSessionViewModel
    @FetchRequest private var sessions: FetchedResults<PracticeSession>

    @State private var selectedSession: PracticeSession?
    @State private var showingSessionDetail = false
    @State private var sessionPendingDeletion: PracticeSession?
    @State private var showingDeleteAlert = false
    @StateObject private var analyticsViewModel = PracticeTrackerViewModel()

    init(team: Team, onSwitchTeam: (() -> Void)? = nil) {
        self.team = team
        self.onSwitchTeam = onSwitchTeam
        _sessions = CoreDataRequestBuilder.createPracticeSessionFetchRequest(for: team)
    }

    var body: some View {
        NavigationStack {
            List {
                if !sessions.isEmpty {
                    SwiftUI.Section {
                        PracticeTrackerOverviewSection(
                            isCalculating: $analyticsViewModel.isCalculating,
                            totals: analyticsViewModel.totals,
                            sessionCount: sessions.count,
                            topSkillIssues: analyticsViewModel.cachedTopSkillIssues,
                            athleteLoads: analyticsViewModel.cachedAthleteLoads
                        )
                    }
                }
                SwiftUI.Section(header: Text("Run-thru History")) {
                    PracticeTrackerSessionsSection(
                        sessions: Array(sessions),
                        selectedSession: $selectedSession,
                        showingSessionDetail: $showingSessionDetail,
                        sessionPendingDeletion: $sessionPendingDeletion,
                        showingDeleteAlert: $showingDeleteAlert,
                        onSessionSelected: handleSessionSelected,
                        onDeleteSession: handleDeleteSession,
                        onAddSession: handleAddSession
                    )
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Run-thrus")
            .toolbar {
                toolbarContent
            }
            .fullScreenCover(isPresented: addSessionBinding) {
                AddPracticeSessionView(team: team)
                    .environmentObject(practiceSessionViewModel)
            }
            .sheet(isPresented: $showingSessionDetail) {
                sessionDetailSheet
            }
            .alert("Delete this session?", isPresented: $showingDeleteAlert) {
                deleteAlertButtons
            }
            .onChange(of: practiceSessionViewModel.lastCreatedSessionID) { _ in
                handleNewSessionCreated()
            }
            .onChange(of: sessions.count) { _ in
                analyticsViewModel.updateAnalyticsIfNeeded(for: Array(sessions))
            }
            .onAppear {
                analyticsViewModel.updateAnalyticsIfNeeded(for: Array(sessions))
            }
            .onDisappear {
                analyticsViewModel.cancelAnalytics()
            }
        }
    }
    
    private var addSessionBinding: Binding<Bool> {
        Binding(
            get: { practiceSessionViewModel.showingAddSession },
            set: { practiceSessionViewModel.showingAddSession = $0 }
        )
    }
    
    // MARK: - Toolbar Content
    
    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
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
                practiceSessionViewModel.prepareForNewSession()
            } label: {
                Label("Add Run-thru", systemImage: "plus")
            }
        }
    }
    
    // MARK: - Sheet Content
    
    @ViewBuilder
    private var sessionDetailSheet: some View {
        if let session = selectedSession {
            PracticeSessionDetailView(session: session)
        } else {
            Text("No session selected")
                .font(.headline)
        }
    }
    
    // MARK: - Alert Buttons
    
    @ViewBuilder
    private var deleteAlertButtons: some View {
        Button("Delete", role: .destructive) {
            handleConfirmDelete()
        }
        Button("Cancel", role: .cancel) {
            sessionPendingDeletion = nil
        }
    }
    
    // MARK: - Action Handlers
    
    private func handleSessionSelected(_ session: PracticeSession) {
        selectedSession = session
        showingSessionDetail = true
    }
    
    private func handleDeleteSession(_ session: PracticeSession) {
        sessionPendingDeletion = session
        showingDeleteAlert = true
    }
    
    private func handleAddSession() {
        practiceSessionViewModel.prepareForNewSession()
    }
    
    private func handleNewSessionCreated() {
        guard let objectID = practiceSessionViewModel.lastCreatedSessionID else { return }
        do {
            if let session = try viewContext.existingObject(with: objectID) as? PracticeSession {
                selectedSession = session
                showingSessionDetail = true
            }
        } catch {
            // Failed to fetch new session: \(error)
        }
    }
    
    private func handleConfirmDelete() {
        if let pending = sessionPendingDeletion {
            Task {
                await practiceSessionViewModel.deleteSession(pending, context: viewContext)
            }
            sessionPendingDeletion = nil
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
        .environmentObject(PracticeSessionViewModel())
}