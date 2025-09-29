import SwiftUI
import CoreData

extension Notification.Name {
    static let athleteDataChanged = Notification.Name("athleteDataChanged")
}

private enum TeamTab: Hashable {
    case overview
    case athletes
    case routine
    case practice
}

struct TeamWorkspaceView: View {
    let team: Team
    @Environment(\.dismiss) private var dismiss
    @StateObject private var selectionService = TeamSelectionService.shared
    @StateObject private var teamDataService = TeamDataService()
    @StateObject private var athleteViewModel = AthleteViewModel()
    @StateObject private var skillViewModel = SkillViewModel()
    @StateObject private var routineViewModel = RoutineViewModel()
    @StateObject private var performanceOptimizer = PerformanceOptimizer.shared
    @State private var selectedTab: TeamTab = .overview
    @State private var loadedTabs: Set<TeamTab> = [.overview]
    @State private var isInitialLoad = true

    init(team: Team) {
        self.team = team
    }

    private func handleSwitchTeam() {
        selectionService.clearSelection()
        dismiss()
    }

    private var loadingMessage: String? {
        if selectionService.isLoading {
            return "Loading team…"
        }
        if teamDataService.isLoading {
            return "Syncing team data…"
        }
        return nil
    }

    var body: some View {
        ZStack {
            TabView(selection: $selectedTab) {
                TeamOverviewTab(
                    team: team,
                    athleteCount: teamDataService.athleteCount,
                    sessionCount: teamDataService.sessionCount,
                    onSwitchTeam: handleSwitchTeam
                )
                .tabItem {
                    Image(systemName: "house.fill")
                    Text("Overview")
                }
                .tag(TeamTab.overview)

                LazyTab(isLoaded: loadedTabs.contains(.athletes)) {
                    TeamAthletesTab(team: team, onSwitchTeam: handleSwitchTeam)
                        .environmentObject(athleteViewModel)
                } placeholder: {
                    TabLoadingPlaceholder(title: "Athletes")
                }
                .tabItem {
                    Image(systemName: "person.3")
                    Text("Athletes")
                }
                .tag(TeamTab.athletes)

                LazyTab(isLoaded: loadedTabs.contains(.routine)) {
                    RoutineTab(
                        team: team,
                        routine: team.routine,
                        routineViewModel: routineViewModel,
                        skillViewModel: skillViewModel,
                        onSwitchTeam: handleSwitchTeam
                    )
                } placeholder: {
                    TabLoadingPlaceholder(title: "Routine")
                }
                .tabItem {
                    Image(systemName: "list.bullet.rectangle")
                    Text("Routine")
                }
                .tag(TeamTab.routine)

                LazyTab(isLoaded: loadedTabs.contains(.practice)) {
                    PracticeTrackerView(team: team, onSwitchTeam: handleSwitchTeam)
                } placeholder: {
                    TabLoadingPlaceholder(title: "Run-thrus")
                }
                .tabItem {
                    Image(systemName: "chart.bar.doc.horizontal")
                    Text("Run-thrus")
                }
                .tag(TeamTab.practice)
            }

            if let message = loadingMessage {
                LoadingOverlayView(message: message)
            }
        }
        .navigationTitle(team.name ?? "Team")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button("Switch Team") {
                    handleSwitchTeam()
                }
            }
        }
        .onAppear {
            selectedTab = .overview
            loadedTabs = [.overview]
            
            // Defer heavy operations to avoid blocking initial UI
            if isInitialLoad {
                isInitialLoad = false
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                    athleteViewModel.setTeam(team)
                    teamDataService.loadDataForTeam(team)
                }
            } else {
                // Refresh cache if stale when returning to view
                _ = teamDataService.refreshIfStale()
            }
        }
        .onChange(of: selectedTab) {
            loadedTabs.insert(selectedTab)
        }
    }
}

private struct RoutineTab: View {
    let team: Team
    let routine: Routine?
    @ObservedObject var routineViewModel: RoutineViewModel
    @ObservedObject var skillViewModel: SkillViewModel
    let onSwitchTeam: () -> Void

    var body: some View {
        NavigationStack {
            if let routine = routine {
                FlexibleRoutineView(routine: routine)
                    .environmentObject(skillViewModel)
            } else {
                noRoutineView
            }
        }
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button {
                    onSwitchTeam()
                } label: {
                    Label("Switch Team", systemImage: "arrow.uturn.backward")
                }
            }
        }
    }

    private var noRoutineView: some View {
        VStack(spacing: 24) {
            Image(systemName: "list.bullet.rectangle")
                .font(.system(size: 64))
                .foregroundColor(.secondary.opacity(0.7))

            VStack(spacing: 8) {
                Text("No Routine Yet")
                    .font(.title2)
                    .fontWeight(.semibold)
                    .foregroundColor(.primary)

                Text("Create a routine to start building your team's performance")
                    .font(.body)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }

            Button(action: {
                Task {
                    await routineViewModel.addRoutine(to: team)
                }
            }) {
                Label("Create Routine", systemImage: "plus")
                    .font(.headline)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        }
        .padding(.vertical, 48)
        .padding(.horizontal)
    }
}

private struct TeamOverviewTab: View {
    let team: Team
    let athleteCount: Int
    let sessionCount: Int
    let onSwitchTeam: () -> Void
    @StateObject private var skillCountingService = SkillCountingService.shared
    @State private var skillCounts: [CategorySkillCount] = []

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    VStack(alignment: .leading, spacing: 16) {
                        HStack(alignment: .firstTextBaseline) {
                            Text(team.name ?? "Unnamed Team")
                                .font(.largeTitle)
                                .fontWeight(.bold)
                            Spacer()
                            LevelBadge(level: Int(team.level))
                        }
                        HStack(spacing: 20) {
                            TeamStatCard(
                                title: "Athletes",
                                value: "\(athleteCount)",
                                icon: "person.3.fill",
                                color: .blue
                            )
                            TeamStatCard(
                                title: "Practice Sessions",
                                value: "\(sessionCount)",
                                icon: "chart.bar.doc.horizontal.fill",
                                color: .green
                            )
                            TeamStatCard(
                                title: "Routine",
                                value: team.routine != nil ? "Created" : "None",
                                icon: "list.bullet.rectangle.fill",
                                color: team.routine != nil ? .orange : .gray
                            )
                        }
                    }
                    .padding()
                            .background(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .fill(Color.gray.opacity(0.1))
                            )
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Quick Actions")
                            .font(.headline)
                            .padding(.horizontal)
                        LazyVGrid(columns: [
                            GridItem(.flexible()),
                            GridItem(.flexible())
                        ], spacing: 12) {
                            NavigationLink(destination: TeamDetailsView(team: team)) {
                                QuickActionCardContent(
                                    title: "Team Details",
                                    icon: "info.circle",
                                    color: .indigo,
                                    isEnabled: true
                                )
                            }
                            .buttonStyle(PlainButtonStyle())
                            
                            if let routine = team.routine {
                                NavigationLink(destination: FlexibleRoutineView(routine: routine)) {
                                    QuickActionCardContent(
                                        title: "View Routine",
                                        icon: "list.bullet.rectangle",
                                        color: .orange,
                                        isEnabled: true
                                    )
                                }
                                .buttonStyle(PlainButtonStyle())
                            } else {
                                QuickActionCardContent(
                                    title: "View Routine",
                                    icon: "list.bullet.rectangle",
                                    color: .orange,
                                    isEnabled: false
                                )
                            }
                            
                            NavigationLink(destination: PracticeTrackerView(team: team, onSwitchTeam: onSwitchTeam)) {
                                QuickActionCardContent(
                                    title: "Practice Tracker",
                                    icon: "chart.bar.doc.horizontal",
                                    color: .green,
                                    isEnabled: true
                                )
                            }
                            .buttonStyle(PlainButtonStyle())
                            
                            NavigationLink(destination: AddAthleteView(team: team)) {
                                QuickActionCardContent(
                                    title: "Add Athletes",
                                    icon: "person.badge.plus",
                                    color: .blue,
                                    isEnabled: true
                                )
                            }
                            .buttonStyle(PlainButtonStyle())
                            
                            if team.routine != nil {
                                NavigationLink(destination: RoutineScoringView(team: team)) {
                                    QuickActionCardContent(
                                        title: "Routine Scoring",
                                        icon: "star.circle",
                                        color: .purple,
                                        isEnabled: true
                                    )
                                }
                                .buttonStyle(PlainButtonStyle())
                            } else {
                                QuickActionCardContent(
                                    title: "Routine Scoring",
                                    icon: "star.circle",
                                    color: .purple,
                                    isEnabled: false
                                )
                            }
                        }
                        .padding(.horizontal)
                    }
                    
                    // Skill Counters Section
                    if team.routine != nil {
                        SkillCountersView(skillCounts: skillCounts)
                    }
                }
                .padding()
            }
            .navigationTitle("Overview")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button {
                        onSwitchTeam()
                    } label: {
                        Label("Switch Team", systemImage: "arrow.uturn.backward")
                    }
                }
            }
            .onAppear {
                loadSkillCounts()
            }
            .onReceive(NotificationCenter.default.publisher(for: .athleteDataChanged)) { _ in
                loadSkillCounts()
            }
        }
    }
    
    private func loadSkillCounts() {
        // Safely load skill counts with error handling
        DispatchQueue.main.async {
            self.skillCounts = self.skillCountingService.getSkillCountsForTeam(self.team as NSManagedObject)
        }
    }
}

private struct TeamAthletesTab: View {
    let team: Team
    let onSwitchTeam: () -> Void
    @EnvironmentObject var athleteViewModel: AthleteViewModel
    @State private var refreshTrigger = false
    
    @FetchRequest private var athletes: FetchedResults<Athlete>
    
    init(team: Team, onSwitchTeam: @escaping () -> Void) {
        self.team = team
        self.onSwitchTeam = onSwitchTeam
        // Optimize fetch request to avoid loading unnecessary relationships
        self._athletes = CoreDataRequestBuilder.createAthleteFetchRequest(for: team)
    }
    
    /// Refreshes the view when athlete data changes
    private func refreshView() {
        refreshTrigger.toggle()
    }

    var body: some View {
        NavigationStack {
            List {
                if athletes.isEmpty {
                    EmptyStateView(
                        systemImage: "person.3",
                        title: "No athletes yet",
                        message: "Add athletes to build your roster",
                        actionTitle: "Add Athlete"
                    ) {
                        athleteViewModel.prepareForAddAthlete()
                        athleteViewModel.showingAddAthlete = true
                    }
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                } else {
                    ForEach(athletes, id: \.objectID) { athlete in
                        EnhancedAthleteRowView(
                            athlete: athlete,
                            athleteViewModel: athleteViewModel
                        )
                    }
                    .onDelete(perform: deleteAthletes)
                    .id(refreshTrigger) // Force refresh when trigger changes
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Athletes (\(athletes.count))")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button {
                        onSwitchTeam()
                    } label: {
                        Label("Switch Team", systemImage: "arrow.uturn.backward")
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Add Athlete") {
                        athleteViewModel.prepareForAddAthlete()
                        athleteViewModel.showingAddAthlete = true
                    }
                }
            }
            .sheet(isPresented: $athleteViewModel.showingAddAthlete) {
                AddAthleteView(team: team)
                    .environmentObject(athleteViewModel)
                    .onDisappear {
                        refreshView()
                    }
            }
            .onReceive(NotificationCenter.default.publisher(for: .athleteDataChanged)) { _ in
                refreshView()
            }
            .onAppear {
                refreshView()
            }
        }
    }

    private func deleteAthletes(offsets: IndexSet) {
        Task {
            for index in offsets {
                await athleteViewModel.deleteAthlete(athletes[index])
            }
        }
    }
}

private struct QuickActionCardContent: View {
    let title: String
    let icon: String
    let color: Color
    let isEnabled: Bool

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(isEnabled ? color : .gray)
            Text(title)
                .font(.caption.weight(.medium))
                .foregroundColor(isEnabled ? .primary : .secondary)
                .multilineTextAlignment(.center)
        }
        .frame(height: 80)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.gray.opacity(0.1))
        )
        .opacity(isEnabled ? 1.0 : 0.6)
    }
}

private struct TeamStatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundColor(color)
            Text(value)
                .font(.headline.weight(.semibold))
                .foregroundColor(.primary)
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color.gray.opacity(0.1))
        )
    }
}

private struct EnhancedAthleteRowView: View {
    let athlete: Athlete
    @ObservedObject var athleteViewModel: AthleteViewModel
    @State private var isExpanded = false
    
    // Cache expensive computations to avoid recalculation
    @State private var cachedSkillStats: AthleteSkillStats?
    @State private var cachedSkillAssignments: [SkillAssignment] = []
    @State private var isComputingStats = false
    
    // Task cancellation for async operations
    @State private var dataLoadingTask: Task<Void, Never>?
    
    private var athleteName: String {
        athlete.name ?? "Unnamed Athlete"
    }
    
    private var skillStats: AthleteSkillStats {
        if let cached = cachedSkillStats {
            return cached
        }
        // Return empty stats while computing
        return AthleteSkillStats(totalSkills: 0, sections: [], sequenceSkills: 0)
    }
    
    private var skillAssignments: [SkillAssignment] {
        return cachedSkillAssignments
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Main athlete info row
            HStack(spacing: 12) {
                Image(systemName: "person.circle.fill")
                    .font(.title2)
                    .foregroundColor(.blue)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(athleteName)
                        .font(.body.weight(.medium))
                        .foregroundColor(.primary)
                    
                    if skillStats.hasSkills {
                        HStack(spacing: 12) {
                            Label("\(skillStats.totalSkills) skills", systemImage: "star.fill")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            
                            Label("\(skillStats.sectionCount) sections", systemImage: "list.bullet")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            
                            if skillStats.sequenceSkills > 0 {
                                Label("\(skillStats.sequenceSkills) sequences", systemImage: "arrow.triangle.2.circlepath")
                                    .font(.caption)
                                    .foregroundColor(.orange)
                            }
                        }
                    } else {
                        Text("No skills assigned")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                
                Spacer()
                
                if skillStats.hasSkills {
                    Button(action: { 
                        withAnimation(.easeInOut(duration: 0.3)) {
                            isExpanded.toggle()
                        }
                    }) {
                        Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }
            .padding(.vertical, 4)
            
            // Expanded skill details
            if isExpanded && skillStats.hasSkills {
                VStack(alignment: .leading, spacing: 8) {
                    Divider()
                    
                    ForEach(groupedSkills, id: \.sectionName) { section in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(section.sectionName)
                                .font(.caption.weight(.semibold))
                                .foregroundColor(.blue)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 2)
                                .background(Color.blue.opacity(0.1))
                                .cornerRadius(4)
                            
                            ForEach(section.skills) { skill in
                                HStack {
                                    Text(skill.skillName)
                                        .font(.caption)
                                        .foregroundColor(.primary)
                                    
                                    Spacer()
                                    
                                    HStack(spacing: 4) {
                                        Text(skill.difficulty)
                                            .font(.caption2)
                                            .padding(.horizontal, 4)
                                            .padding(.vertical, 2)
                                            .background(difficultyColor(for: skill.difficulty))
                                            .foregroundColor(.white)
                                            .cornerRadius(3)
                                        
                                        if skill.isSequence {
                                            Image(systemName: "arrow.triangle.2.circlepath")
                                                .font(.caption2)
                                                .foregroundColor(.orange)
                                        }
                                    }
                                }
                                .padding(.leading, 12)
                            }
                        }
                    }
                }
                .padding(.top, 4)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture {
            if skillStats.hasSkills {
                withAnimation(.easeInOut(duration: 0.3)) {
                    isExpanded.toggle()
                }
            }
        }
        .onAppear {
            loadAthleteDataAsync()
        }
        .onDisappear {
            dataLoadingTask?.cancel()
            dataLoadingTask = nil
        }
        .onReceive(NotificationCenter.default.publisher(for: .athleteDataChanged)) { _ in
            loadAthleteDataAsync()
        }
    }
    
    private var groupedSkills: [SkillSection] {
        let grouped = Dictionary(grouping: skillAssignments) { $0.sectionName }
        return grouped.map { sectionName, skills in
            SkillSection(sectionName: sectionName, skills: skills.sorted { $0.sectionOrder < $1.sectionOrder })
        }.sorted { $0.sectionName < $1.sectionName }
    }
    
    private func difficultyColor(for difficulty: String) -> Color {
        return AppConfiguration.Difficulty.color(for: difficulty)
    }
    
    private func loadAthleteDataAsync() {
        guard !isComputingStats else { return }
        isComputingStats = true
        
        // Cancel any existing task
        dataLoadingTask?.cancel()
        
        dataLoadingTask = Task {
            do {
                let result = try await PerformanceOptimizer.shared.performHeavyOperation {
                    let stats = athleteViewModel.getSkillAssignmentStats(for: athlete)
                    let assignments = athleteViewModel.getSkillAssignments(for: athlete)
                    return (stats, assignments)
                }
                
                // Check if task was cancelled before updating UI
                guard !Task.isCancelled else { return }
                
                await MainActor.run {
                    cachedSkillStats = result.0
                    cachedSkillAssignments = result.1
                    isComputingStats = false
                }
            } catch {
                // Check if task was cancelled before updating UI
                guard !Task.isCancelled else { return }
                
                await MainActor.run {
                    isComputingStats = false
                }
                print("Error loading athlete data: \(error)")
            }
        }
    }
}

private struct SkillSection {
    let sectionName: String
    let skills: [SkillAssignment]
}

private struct LoadingOverlayView: View {
    let message: String

    var body: some View {
        ZStack {
            Color.black.opacity(0.2)
                .ignoresSafeArea()

            VStack(spacing: 12) {
                ProgressView()
                    .scaleEffect(1.2)
                Text(message)
                    .font(.headline)
                    .foregroundColor(.primary)
            }
            .padding(24)
            .background(.ultraThinMaterial)
            .cornerRadius(16)
        }
        .transition(.opacity)
    }
}

private struct TabLoadingPlaceholder: View {
    let title: String

    var body: some View {
        VStack(spacing: 12) {
            Spacer()
            ProgressView()
            Text("Preparing \(title)…")
                .font(.subheadline)
                .foregroundColor(.secondary)
            Spacer()
        }
        .frame(maxWidth: .infinity)
        .background(Color(.systemGroupedBackground))
    }
}

private struct LazyTab<Content: View, Placeholder: View>: View {
    let isLoaded: Bool
    let buildContent: () -> Content
    let buildPlaceholder: () -> Placeholder

    init(
        isLoaded: Bool,
        @ViewBuilder content: @escaping () -> Content,
        @ViewBuilder placeholder: @escaping () -> Placeholder
    ) {
        self.isLoaded = isLoaded
        self.buildContent = content
        self.buildPlaceholder = placeholder
    }

    var body: some View {
        Group {
            if isLoaded {
                buildContent()
            } else {
                buildPlaceholder()
            }
        }
    }
}

private struct AthleteRowView: View {
    let name: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "person.circle.fill")
                .font(.title2)
                .foregroundColor(.blue)
            Text(name)
                .font(.body)
            Spacer()
        }
        .padding(.vertical, 4)
    }
}

private struct TeamWorkspacePreview: View {
    let context: NSManagedObjectContext
    let team: Team

    init() {
        let ctx = PersistenceController.preview.container.viewContext
        self.context = ctx
        let team = Team(context: ctx)
        team.id = UUID()
        team.name = "Sample Team"
        team.level = 1
        team.createdDate = Date()
        self.team = team
    }

    var body: some View {
        TeamWorkspaceView(team: team)
            .environment(\.managedObjectContext, context)
    }
}

#Preview {
    TeamWorkspacePreview()
}
