import SwiftUI
import CoreData

struct PracticeTrackerView: View {
    let team: Team
    @Environment(\.managedObjectContext) private var viewContext
    @StateObject private var viewModel = PracticeSessionViewModel()
    @FetchRequest private var sessions: FetchedResults<PracticeSession>

    @State private var selectedSession: PracticeSession?
    @State private var showingSessionDetail = false
    @State private var sessionPendingDeletion: PracticeSession?
    @State private var showingDeleteAlert = false
    
    // Cached analytics data
    @State private var cachedTotals: PracticeAnalytics.Totals?
    @State private var cachedTopSkillIssues: [PracticeAnalytics.SkillSummary] = []
    @State private var cachedAthleteLoads: [PracticeAnalytics.AthleteSummary] = []
    @State private var lastSessionCount = 0
    @State private var isCalculating = false

    init(team: Team) {
        self.team = team
        _sessions = FetchRequest(
            sortDescriptors: [NSSortDescriptor(keyPath: \PracticeSession.date, ascending: false)],
            predicate: NSPredicate(format: "team == %@", team)
        )
    }

    // Remove the expensive computed property that was blocking the main thread

    private var totals: PracticeAnalytics.Totals {
        if let cached = cachedTotals {
            return cached
        }
        // Return empty totals while calculating
        return PracticeAnalytics.Totals(attempts: 0, totalDeduction: 0, majorFaults: 0, hitRate: 0, averageDeduction: 0)
    }

    private var topSkillIssues: [PracticeAnalytics.SkillSummary] {
        return cachedTopSkillIssues
    }

    private var athleteLoads: [PracticeAnalytics.AthleteSummary] {
        return cachedAthleteLoads
    }

    var body: some View {
        NavigationStack {
            List {
                if !sessions.isEmpty {
                    SwiftUI.Section {
                        if isCalculating {
                            HStack {
                                ProgressView()
                                    .scaleEffect(0.8)
                                Text("Calculating analytics...")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                            .listRowSeparator(.hidden)
                        } else {
                            PracticeOverviewCard(
                                totals: totals,
                                sessionCount: sessions.count,
                                topSkillIssues: topSkillIssues,
                                athleteLoads: athleteLoads
                            )
                            .listRowSeparator(.hidden)
                        }
                    }
                }

                SwiftUI.Section(header: Text("Sessions")) {
                    if sessions.isEmpty {
                        EmptyStateView(
                            systemImage: "chart.line.uptrend.xyaxis",
                            title: "No sessions logged",
                            message: "Track practice run-throughs to spot weak skills early.",
                            actionTitle: "Add Session"
                        ) {
                            viewModel.prepareForNewSession()
                        }
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                    } else {
                        ForEach(sessions, id: \.objectID) { session in
                            Button {
                                selectedSession = session
                                showingSessionDetail = true
                            } label: {
                                PracticeSessionRow(session: session)
                            }
                            .buttonStyle(.plain)
                            .listRowSeparator(.visible)
                            .swipeActions(edge: .trailing) {
                                Button(role: .destructive) {
                                    sessionPendingDeletion = session
                                    showingDeleteAlert = true
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Practice")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        viewModel.prepareForNewSession()
                    } label: {
                        Label("Add Session", systemImage: "plus")
                    }
                }
            }
            .sheet(isPresented: $viewModel.showingAddSession) {
                AddPracticeSessionView(team: team)
                    .environmentObject(viewModel)
            }
            .sheet(isPresented: $showingSessionDetail) {
                if let session = selectedSession {
                    PracticeSessionDetailView(session: session)
                } else {
                    Text("No session selected")
                        .font(.headline)
                }
            }
            .alert("Delete this session?", isPresented: $showingDeleteAlert) {
                Button("Delete", role: .destructive) {
                    if let pending = sessionPendingDeletion {
                        Task {
                            await viewModel.deleteSession(pending, context: viewContext)
                        }
                        sessionPendingDeletion = nil
                    }
                }
                Button("Cancel", role: .cancel) {
                    sessionPendingDeletion = nil
                }
            }
            .onChange(of: viewModel.lastCreatedSessionID) { oldValue, newValue in
                guard let objectID = newValue else { return }
                do {
                    if let session = try viewContext.existingObject(with: objectID) as? PracticeSession {
                        selectedSession = session
                        showingSessionDetail = true
                    }
                } catch {
                    // Failed to fetch new session: \(error)
                }
            }
            .onChange(of: sessions.count) {
                updateCacheIfNeeded()
            }
            .onAppear {
                updateCacheIfNeeded()
            }
        }
    }
    
    private func updateCacheIfNeeded() {
        // Only recalculate if the number of sessions has changed
        if sessions.count != lastSessionCount && !isCalculating {
            lastSessionCount = sessions.count
            calculateAnalyticsAsync()
        }
    }
    
    private func calculateAnalyticsAsync() {
        guard !isCalculating else { return }
        isCalculating = true
        
        // Capture sessions array to avoid accessing @FetchRequest from background thread
        let sessionArray = Array(sessions)
        
        DispatchQueue.global(qos: .userInitiated).async {
            // Perform the expensive aggregation on background thread
            let records = sessionArray.flatMap { $0.performanceRecords() }
            let calculatedTotals = PracticeAnalytics.totals(for: records)
            let calculatedTopSkillIssues = PracticeAnalytics
                .summariesBySkill(for: records)
                .filter { $0.attempts >= 2 && ($0.majorFaults > 0 || $0.averageDeduction >= 0.25) }
                .prefix(3)
                .map { $0 }
            let calculatedAthleteLoads = PracticeAnalytics
                .summariesByAthlete(for: records)
                .prefix(3)
                .map { $0 }
            
            DispatchQueue.main.async {
                self.cachedTotals = calculatedTotals
                self.cachedTopSkillIssues = calculatedTopSkillIssues
                self.cachedAthleteLoads = calculatedAthleteLoads
                self.isCalculating = false
            }
        }
    }
}

private struct PracticeOverviewCard: View {
    let totals: PracticeAnalytics.Totals
    let sessionCount: Int
    let topSkillIssues: [PracticeAnalytics.SkillSummary]
    let athleteLoads: [PracticeAnalytics.AthleteSummary]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Total Deductions")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text(totals.totalDeduction, format: .number.precision(.fractionLength(2)))
                        .font(.title2.weight(.semibold))
                }
                Spacer()
                VStack(alignment: .leading, spacing: 4) {
                    Text("Hit Rate")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text(hitRateString)
                        .font(.title2.weight(.semibold))
                        .foregroundColor(totals.hitRate >= 0.8 ? .green : .orange)
                }
                Spacer()
                VStack(alignment: .leading, spacing: 4) {
                    Text("Sessions")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text("\(sessionCount)")
                        .font(.title2.weight(.semibold))
                }
            }

            Divider()

            HStack(alignment: .top, spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Skills needing reps")
                        .font(.footnote.weight(.semibold))
                        .foregroundColor(.secondary)
                    if topSkillIssues.isEmpty {
                        Text("Nothing flagged yet")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    } else {
                        ForEach(topSkillIssues) { summary in
                            HStack {
                                Text(summary.skillName)
                                Spacer()
                                Text(summary.averageDeduction, format: .number.precision(.fractionLength(2)))
                                    .font(.caption)
                                    .foregroundColor(.orange)
                            }
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Athlete load")
                        .font(.footnote.weight(.semibold))
                        .foregroundColor(.secondary)
                    if athleteLoads.isEmpty {
                        Text("Assignments balanced")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    } else {
                        ForEach(athleteLoads) { summary in
                            HStack {
                                Text(summary.athleteName)
                                Spacer()
                                Text("\(summary.attempts) reps")
                                    .font(.caption)
                                    .foregroundColor(.primary)
                            }
                        }
                    }
                }
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color(.secondarySystemBackground))
        )
    }

    private var hitRateString: String {
        let percentage = totals.hitRate * 100
        return percentage.formatted(.number.precision(.fractionLength(0...1))) + "%"
    }
}

private struct PracticeSessionRow: View {
    @ObservedObject var session: PracticeSession
    @State private var cachedTotals: PracticeAnalytics.Totals?
    @State private var cachedWorstSkill: PracticeAnalytics.SkillSummary?
    @State private var isLoading = false

    private var sessionDate: Date {
        session.value(forKey: "date") as? Date ?? Date()
    }

    private var totals: PracticeAnalytics.Totals {
        cachedTotals ?? PracticeAnalytics.Totals(attempts: 0, totalDeduction: 0, majorFaults: 0, hitRate: 0, averageDeduction: 0)
    }

    private var worstSkill: PracticeAnalytics.SkillSummary? {
        cachedWorstSkill
    }
    
    private func loadAnalyticsAsync() {
        guard !isLoading else { return }
        isLoading = true
        
        DispatchQueue.global(qos: .utility).async {
            let records = session.performanceRecords()
            let calculatedTotals = PracticeAnalytics.totals(for: records)
            let calculatedWorstSkill = PracticeAnalytics.summariesBySkill(for: records).first
            
            DispatchQueue.main.async {
                self.cachedTotals = calculatedTotals
                self.cachedWorstSkill = calculatedWorstSkill
                self.isLoading = false
            }
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(sessionDate, style: .date)
                        .font(.headline)
                    Text(sessionDate, style: .time)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                Spacer()
                Text(totalDeductionString)
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(.primary)
            }

            if let focus = session.focus, !focus.isEmpty {
                Text(focus)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            HStack(spacing: 12) {
                Label("\(totals.majorFaults) major", systemImage: "exclamationmark.triangle")
                    .font(.caption)
                    .foregroundColor(totals.majorFaults > 0 ? .red : .secondary)

                Label(hitRateString, systemImage: "checkmark.seal")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            if let worstSkill {
                Text("Focus: \(worstSkill.skillName)")
                    .font(.caption)
                    .foregroundColor(.orange)
            }
        }
        .padding(.vertical, 8)
        .onAppear {
            loadAnalyticsAsync()
        }
    }

    private var totalDeductionString: String {
        totals.totalDeduction.formatted(.number.precision(.fractionLength(2))) + " pts"
    }

    private var hitRateString: String {
        let percentage = totals.hitRate * 100
        return percentage.formatted(.number.precision(.fractionLength(0...1))) + "% hits"
    }
}
