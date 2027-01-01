import CoreData
import SwiftUI

struct PracticeTrackerView: View {
    @State private var showingFetchErrorAlert = false
    @State private var fetchErrorMessage: String?
    @State private var showingNewRunThruFlow = false
    @AppStorage("useNewRunThruFlow") private var useNewRunThruFlow: Bool = false
    // Unify ViewModels into a single source of truth for this view.
    @EnvironmentObject private var practiceTrackerViewModel: PracticeTrackerViewModel
    @EnvironmentObject private var workspaceViewModel: TeamWorkspaceViewModel

    // SectionedFetchRequest for sessions (Optimization: Grouping in CoreData)
    @SectionedFetchRequest(
        sectionIdentifier: \PracticeSession.sectionIdentifier,
        sortDescriptors: [SortDescriptor(\PracticeSession.date, order: .reverse)],
        animation: .default
    )
    private var sessions

    init(team: Team?) {
        let predicate: NSPredicate
        if let team = team, !TestConfig.isRunningTests {
            predicate = NSPredicate(format: "team == %@", team)
        } else {
            // Hide all if testing or no team provided
            predicate = NSPredicate(value: false)
        }

        // Initialize SectionedFetchRequest
        self._sessions = SectionedFetchRequest(
            sectionIdentifier: \PracticeSession.sectionIdentifier,
            sortDescriptors: [SortDescriptor(\PracticeSession.date, order: .reverse)],
            predicate: predicate,
            animation: .default
        )
    }

    // Helper formatter for displaying section headers
    private static let displayDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter
    }()

    var body: some View {
        // Wrap in Group to ensure navigationDestination is outside the List lazy container
        practiceTrackerList
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(BrandTheme.ColorToken.paper)
            .navigationBarBackButtonHidden(true)
        .onAppear {
            guard workspaceViewModel.selectedTab != .practice else { return }
            DispatchQueue.main.async {
                workspaceViewModel.selectedTab = .practice
            }
        }
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                Button {
                    practiceTrackerViewModel.prepareForNewSession()
                } label: {
                    BrandIconView(icon: .plus, size: 20)
                }
                .accessibilityLabel("Add Practice Session")

                Menu {
                    Toggle(isOn: $useNewRunThruFlow) {
                        BrandSystemLabel(title: "New Practice Session Flow (Beta)", systemName: "sparkles")
                    }
                    .accessibilityHint("Switches between the classic and new practice session creation flow")
                } label: {
                    BrandIconView(icon: .more, size: 22)
                }
                .accessibilityLabel("Options")
            }
        }
        .sheet(isPresented: $practiceTrackerViewModel.showingAddSession) {
            if useNewRunThruFlow, let team = practiceTrackerViewModel.team {
                NewRunThruFlowView(team: team) { session in
                    practiceTrackerViewModel.lastCreatedSession = session
                    practiceTrackerViewModel.sessionsNeedRefresh.toggle()
                }
            } else {
                AddPracticeSessionView(viewModel: practiceTrackerViewModel)
            }
        }
        .modifier(PracticeTrackerAlerts())
        .navigationDestination(for: PracticeSession.self) { session in
            PracticeSessionDetailView(session: session)
        }
    }

    @Environment(\.managedObjectContext) private var viewContext

    // MARK: - List Content

    private var practiceTrackerList: some View {
        Group {
            if sessions.isEmpty {
                EmptyStateView(
                    brandIcon: .practice,
                    title: "No Sessions Yet",
                    message: "Tap + in the toolbar to log your first session",
                    actionTitle: "Add Session",
                    action: { practiceTrackerViewModel.prepareForNewSession() }
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .padding(.top, AppConfiguration.UI.largePadding)
                .background(BrandTheme.ColorToken.paper)
            } else {
                List {
                    if let overviewData = practiceTrackerViewModel.overviewData {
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

                    ForEach(sessions) { section in
                        // section.id is the "yyyy-MM-dd" string.
                        // We can use the date from the first item to display the header nicely.
                        let displayDate: String = {
                            if let firstSession = section.first, let date = firstSession.date {
                                return Self.displayDateFormatter.string(from: date)
                            }
                            return section.id  // Fallback
                        }()

                        SwiftUI.Section(header: Text(displayDate)) {
                            // Pass the section directly as it conforms to RandomAccessCollection
                            // However, PracticeTrackerSessionsSection expects [PracticeSession]
                            // We can convert, but that defeats the purpose of optimization if the section is huge.
                            // But usually sections are small. Array(section) is fine.
                            PracticeTrackerSessionsSection(
                                sessions: Array(section),
                                onSessionSelected: { _ in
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
                .listStyle(.insetGrouped)
                .scrollContentBackground(.hidden)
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
    PracticeTrackerView(team: nil)
        .environmentObject(
            PracticeTrackerViewModel(
                coreDataService: BaseCoreDataService(
                    context: PersistenceController.preview.container.viewContext)))
}
