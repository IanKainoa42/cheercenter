import SwiftUI
import CoreData
import Foundation

struct PracticeTrackerView: View {
    let team: Team
    let onSwitchTeam: (() -> Void)?
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject var appState: AppStateManager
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
    
    // Task cancellation for async operations
    @State private var analyticsTask: Task<Void, Never>?

    init(team: Team, onSwitchTeam: (() -> Void)? = nil) {
        self.team = team
        self.onSwitchTeam = onSwitchTeam
        _sessions = CoreDataRequestBuilder.createPracticeSessionFetchRequest(for: team)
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

                SwiftUI.Section(header: Text("Run-thru History")) {
                    if sessions.isEmpty {
                        EmptyStateView(
                            systemImage: "chart.line.uptrend.xyaxis",
                            title: "No run-thrus logged",
                            message: "Track run-throughs to spot weak skills early.",
                            actionTitle: "Add Run-thru"
                        ) {
                            appState.practiceSessionViewModel.prepareForNewSession()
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
            .navigationTitle("Run-thrus")
            .toolbar {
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
                        appState.practiceSessionViewModel.prepareForNewSession()
                    } label: {
                        Label("Add Run-thru", systemImage: "plus")
                    }
                }
            }
            .fullScreenCover(isPresented: Binding(
                get: { appState.practiceSessionViewModel.showingAddSession },
                set: { appState.practiceSessionViewModel.showingAddSession = $0 }
            )) {
                AddPracticeSessionView(team: team)
                    .environmentObject(appState.practiceSessionViewModel)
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
                            await appState.practiceSessionViewModel.deleteSession(pending, context: viewContext)
                        }
                        sessionPendingDeletion = nil
                    }
                }
                Button("Cancel", role: .cancel) {
                    sessionPendingDeletion = nil
                }
            }
            .onChange(of: appState.practiceSessionViewModel.lastCreatedSessionID) { oldValue, newValue in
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
            .onDisappear {
                analyticsTask?.cancel()
                analyticsTask = nil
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
        
        // Cancel any existing task
        analyticsTask?.cancel()
        
        // Capture sessions array to avoid accessing @FetchRequest from background thread
        let sessionArray = Array(sessions)
        
        analyticsTask = Task {
            // Use memory-optimized processing for large datasets
            let records = await MemoryOptimizer.processInChunksAsync(
                sessionArray,
                chunkSize: 50
            ) { chunk in
                chunk.compactMap { $0.performanceRecords() }
            }
            
            // Process analytics in chunks to avoid memory spikes
            let flattenedRecords = records.flatMap { $0 }
            let calculatedTotals = PracticeAnalytics.totals(for: flattenedRecords)
            let calculatedTopSkillIssues = await MemoryOptimizer.processInChunksAsync(
                flattenedRecords,
                chunkSize: 100
            ) { chunk in
                PracticeAnalytics.summariesBySkill(for: chunk)
            }
            .compactMap { $0 }
            .filter { $0.attempts >= 2 && ($0.majorFaults > 0 || $0.averageDeduction >= 0.25) }
            .prefix(3)
            .map { $0 }
            
            let calculatedAthleteLoads = await MemoryOptimizer.processInChunksAsync(
                flattenedRecords,
                chunkSize: 100
            ) { chunk in
                PracticeAnalytics.summariesByAthlete(for: chunk)
            }
            .compactMap { $0 }
            .prefix(3)
            .map { $0 }
            
            // Check if task was cancelled before updating UI
            guard !Task.isCancelled else { return }
            
            await MainActor.run {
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
                        .foregroundColor(AppConfiguration.Performance.color(forDeduction: totals.totalDeduction))
                }
                Spacer()
                VStack(alignment: .leading, spacing: 4) {
                    Text("Major Faults")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text("\(totals.majorFaults)")
                        .font(.title2.weight(.semibold))
                        .foregroundColor(AppConfiguration.Performance.color(forMajorFaults: totals.majorFaults))
                }
                Spacer()
                VStack(alignment: .leading, spacing: 4) {
                    Text("Run-thrus")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text("\(sessionCount)")
                        .font(.title2.weight(.semibold))
                }
            }

            Divider()

            HStack(alignment: .top, spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Problem skills")
                        .font(.footnote.weight(.semibold))
                        .foregroundColor(.secondary)
                    if topSkillIssues.isEmpty {
                        Text("All skills clean")
                            .font(.caption)
                            .foregroundColor(.green)
                    } else {
                        ForEach(topSkillIssues) { summary in
                            HStack {
                                Text(summary.skillName)
                                    .font(.caption)
                                Spacer()
                                Text(summary.averageDeduction, format: .number.precision(.fractionLength(2)))
                                    .font(.caption)
                                    .foregroundColor(.orange)
                            }
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Performance issues")
                        .font(.footnote.weight(.semibold))
                        .foregroundColor(.secondary)
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text("No-throws:")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Spacer()
                            Text("\(totals.attempts - Int(totals.hitRate * Double(totals.attempts)))")
                                .font(.caption)
                                .foregroundColor(totals.attempts - Int(totals.hitRate * Double(totals.attempts)) > 0 ? .orange : .green)
                        }
                        HStack {
                            Text("Major faults:")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Spacer()
                            Text("\(totals.majorFaults)")
                                .font(.caption)
                                .foregroundColor(AppConfiguration.Performance.color(forMajorFaults: totals.majorFaults))
                        }
                    }
                }
            }
            
            // Future: Absences and Injuries tracking
            VStack(alignment: .leading, spacing: 8) {
                Text("Team status")
                    .font(.footnote.weight(.semibold))
                    .foregroundColor(.secondary)
                HStack {
                    Text("Absences:")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Spacer()
                    Text("0")
                        .font(.caption)
                        .foregroundColor(.green)
                }
                HStack {
                    Text("Injuries:")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Spacer()
                    Text("0")
                        .font(.caption)
                        .foregroundColor(.green)
                }
                Text("Note: Absence and injury tracking features are planned for future release")
                    .font(.caption2)
                    .foregroundColor(.secondary)
                    .italic()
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
    
    // Task cancellation for async operations
    @State private var analyticsTask: Task<Void, Never>?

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
        
        // Cancel any existing task
        analyticsTask?.cancel()
        
        analyticsTask = Task {
            // Use memory-optimized processing for better performance
            let records = await MemoryOptimizer.processInChunksAsync(
                [session],
                chunkSize: 1
            ) { chunk in
                chunk.compactMap { $0.performanceRecords() }
            }
            
            let flattenedRecords = records.flatMap { $0 }
            let calculatedTotals = PracticeAnalytics.totals(for: flattenedRecords)
            let calculatedWorstSkill = await MemoryOptimizer.processInChunksAsync(
                flattenedRecords,
                chunkSize: 50
            ) { chunk in
                PracticeAnalytics.summariesBySkill(for: chunk)
            }
            .compactMap { $0 }
            .first
            
            // Check if task was cancelled before updating UI
            guard !Task.isCancelled else { return }
            
            await MainActor.run {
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
                // Major faults (falls/incomplete)
                Label("\(totals.majorFaults) major", systemImage: "exclamationmark.triangle")
                    .font(.caption)
                    .foregroundColor(totals.majorFaults > 0 ? .red : .secondary)

                // Hit rate
                Label(hitRateString, systemImage: "checkmark.seal")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                // No throws (skills not attempted)
                let noThrows = totals.attempts - Int(totals.hitRate * Double(totals.attempts))
                if noThrows > 0 {
                    Label("\(noThrows) no-throw", systemImage: "xmark.circle")
                        .font(.caption)
                        .foregroundColor(.orange)
                }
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
        .onDisappear {
            analyticsTask?.cancel()
            analyticsTask = nil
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
