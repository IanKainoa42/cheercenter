# Team Management System Architecture

*Last Updated: 2025-01-27*
*Current Implementation: Comprehensive Team Management with Enhanced Analytics and Simplified Service Architecture*

## Overview

The Team Management system provides comprehensive team creation, editing, and management capabilities. The system features a workspace-based interface that organizes all team-related functionality into logical tabs with integrated analytics and performance tracking.

## Architecture Components

### Core Team Management Files

```
Features/TeamManagement/
├── Views/
│   ├── TeamSelectionView.swift
│   ├── AddTeamView.swift
│   ├── TeamDetailsView.swift
│   └── TeamWorkspaceView/
│       ├── TeamWorkspaceView.swift
│       ├── TeamWorkspaceViewModel.swift
│       ├── TeamOverviewTab.swift
│       ├── TeamAthletesTab.swift
│       ├── EnhancedAthleteRowView.swift
│       └── StuntsTab.swift
├── ViewModels/
│   └── TeamViewModel.swift
└── Data/
    └── TeamModels.swift
```

### Service Layer

```
Core/Services/Data/
├── TeamDataService.swift
├── TeamDataService+Helpers.swift
└── Protocols/
    └── DataServiceProtocol.swift
```

## Core Data Integration

### Team Entity

```swift
// Team entity properties
- id: UUID (primary identifier)
- name: String (team name)
- level: Int16 (team level 1-7)
- division: String (optional division)
- tier: String (optional tier)
- sizeClass: String (optional size class)
- createdDate: Date (creation date)
- athletes: Set<Athlete> (one-to-many relationship)
- routine: Routine (one-to-one relationship)
- stuntGroups: Set<StuntGroup> (one-to-many relationship)
- practiceSessions: Set<PracticeSession> (one-to-many relationship)
```

## Team Selection and Creation

### TeamSelectionView.swift

```swift
struct TeamSelectionView: View {
    let onTeamSelected: (Team) -> Void
    @StateObject private var teamDataService = TeamDataService()
    @State private var showingSheet = false
    @State private var sheetType: SheetType = .addTeam
    @State private var teamToDelete: Team?
    @State private var showingDeleteConfirmation = false
    
    private enum SheetType {
        case addTeam
        case editTeam(Team)
    }
    
    @FetchRequest private var teams: FetchedResults<Team>
    
    var body: some View {
        NavigationStack { selectionContent }
        .navigationTitle("Select Team")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("Add Team") {
                    sheetType = .addTeam
                    showingSheet = true
                }
            }
        }
        .sheet(isPresented: $showingSheet) {
            switch sheetType {
            case .addTeam:
                AddTeamView.addTeam {
                    showingSheet = false
                }
            case .editTeam(let team):
                AddTeamView.editTeam(team: team) {
                    showingSheet = false
                }
            }
        }
        .confirmationDialog(
            "Delete Team",
            isPresented: $showingDeleteConfirmation,
            titleVisibility: .visible
        ) {
            Button("Delete Team", role: .destructive) {
                if let team = teamToDelete {
                    Task {
                        await teamDataService.deleteTeam(team)
                    }
                }
            }
        } message: {
            Text("Are you sure you want to delete this team? This action cannot be undone.")
        }
    }
}
```

### AddTeamView.swift

```swift
struct AddTeamView: View {
    let existingTeam: Team?
    let onSave: () -> Void
    let onCancel: () -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    @FocusState private var isTextFieldFocused: Bool

    @State private var teamName = ""
    @State private var selectedLevel = 1
    @State private var selectedDivision = ""
    @State private var selectedAgeCategory = ""
    @State private var selectedTier = ""
    @State private var selectedAgeDivision = ""
    @State private var selectedSizeClass = ""
    @State private var isLoading = false
    @State private var errorMessage: String?

    let availableLevels = Array(1...7)
    let availableDivisions = ["Elite Club", "Elite International", "Prep", "Novice", "CheerABILITIES", "Worlds"]
    let availableAgeCategories = ["Mini", "Youth", "Junior", "Senior", "International", "Open", "Other"]
    let availableTiers = ["Elite", "Premier", "Worlds", "Open", "Other"]
    let availableAgeDivisions = ["Tiny", "Mini", "Youth", "Youth Flex", "Junior", "Junior Flex", "Senior", "Senior Open", "Senior Open Coed", "U16", "U16 Coed", "U18", "U18 Coed", "International Open", "EA Novice", "EA Intermediate", "EA Elite", "Senior Coed", "U18 NT", "U18 Coed NT"]
    let availableSizeClasses = ["XSmall (5–16)", "Small (17–22)", "Medium (23–30)", "Large (31–38)"]

    var canSubmit: Bool {
        !teamName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !isLoading
    }

    var title: String {
        existingTeam == nil ? "New Team" : "Edit Team"
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Team Information") {
                    TextField("Team Name", text: $teamName)
                        .focused($isTextFieldFocused)
                        .textInputAutocapitalization(.words)
                }
                
                Section("Competition Details") {
                    Picker("Level", selection: $selectedLevel) {
                        ForEach(availableLevels, id: \.self) { level in
                            Text("Level \(level)").tag(level)
                        }
                    }
                    
                    Picker("Division", selection: $selectedDivision) {
                        Text("None").tag("")
                        ForEach(availableDivisions, id: \.self) { division in
                            Text(division).tag(division)
                        }
                    }
                    
                    Picker("Age Category", selection: $selectedAgeCategory) {
                        Text("None").tag("")
                        ForEach(availableAgeCategories, id: \.self) { category in
                            Text(category).tag(category)
                        }
                    }
                    
                    Picker("Tier", selection: $selectedTier) {
                        Text("None").tag("")
                        ForEach(availableTiers, id: \.self) { tier in
                            Text(tier).tag(tier)
                        }
                    }
                    
                    Picker("Age Division", selection: $selectedAgeDivision) {
                        Text("None").tag("")
                        ForEach(availableAgeDivisions, id: \.self) { division in
                            Text(division).tag(division)
                        }
                    }
                    
                    Picker("Size Class", selection: $selectedSizeClass) {
                        Text("None").tag("")
                        ForEach(availableSizeClasses, id: \.self) { sizeClass in
                            Text(sizeClass).tag(sizeClass)
                        }
                    }
                }
                
                if let errorMessage = errorMessage {
                    Section {
                        Text(errorMessage)
                            .foregroundColor(.red)
                    }
                }
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        onCancel()
                        dismiss()
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        Task {
                            await saveTeam()
                        }
                    }
                    .disabled(!canSubmit)
                }
            }
            .onAppear {
                if let existing = existingTeam {
                    teamName = existing.name ?? ""
                    selectedLevel = Int(existing.level)
                    selectedDivision = existing.division ?? ""
                    selectedAgeCategory = existing.ageCategory ?? ""
                    selectedTier = existing.tier ?? ""
                    selectedAgeDivision = existing.ageDivision ?? ""
                    selectedSizeClass = existing.sizeClass ?? ""
                }
                isTextFieldFocused = true
            }
        }
    }

    private func saveTeam() async {
        guard canSubmit else {
            errorMessage = "Please enter a team name"
            return
        }
        
        isLoading = true
        errorMessage = nil
        
        do {
            if let existing = existingTeam {
                // Update existing team
                existing.name = teamName.trimmingCharacters(in: .whitespacesAndNewlines)
                existing.level = Int16(selectedLevel)
                existing.division = selectedDivision.isEmpty ? nil : selectedDivision
                existing.ageCategory = selectedAgeCategory.isEmpty ? nil : selectedAgeCategory
                existing.tier = selectedTier.isEmpty ? nil : selectedTier
                existing.ageDivision = selectedAgeDivision.isEmpty ? nil : selectedAgeDivision
                existing.sizeClass = selectedSizeClass.isEmpty ? nil : selectedSizeClass
            } else {
                // Create new team
                let team = Team(context: viewContext)
                team.id = UUID()
                team.name = teamName.trimmingCharacters(in: .whitespacesAndNewlines)
                team.level = Int16(selectedLevel)
                team.division = selectedDivision.isEmpty ? nil : selectedDivision
                team.ageCategory = selectedAgeCategory.isEmpty ? nil : selectedAgeCategory
                team.tier = selectedTier.isEmpty ? nil : selectedTier
                team.ageDivision = selectedAgeDivision.isEmpty ? nil : selectedAgeDivision
                team.sizeClass = selectedSizeClass.isEmpty ? nil : selectedSizeClass
                team.createdDate = Date()
            }
            
            try viewContext.save()
            resetForm()
            onSave()
            dismiss()
        } catch {
            errorMessage = "Failed to save team: \(error.localizedDescription)"
        }
        
        isLoading = false
    }
}
```

## Team Workspace

### TeamWorkspaceView.swift

```swift
struct TeamWorkspaceView: View {
    let team: Team
    let onSwitchTeam: (() -> Void)?
    
    @StateObject private var viewModel = TeamWorkspaceViewModel()
    @StateObject private var teamViewModel = TeamViewModel()
    @StateObject private var athleteViewModel = AthleteViewModel()
    @StateObject private var skillViewModel = SkillViewModel()
    @StateObject private var stuntGroupViewModel = StuntGroupViewModel()
    @StateObject private var practiceSessionViewModel = PracticeSessionViewModel()
    @StateObject private var routineViewModel = RoutineViewModel()
    
    @State private var selectedTab: TeamTab = .overview
    
    enum TeamTab: String, CaseIterable {
        case overview = "Overview"
        case athletes = "Athletes"
        case routine = "Routine"
        case practice = "Practice"
        case stunts = "Stunts"
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Team Header
                TeamHeaderView(
                    team: team,
                    onSwitchTeam: onSwitchTeam
                )
                
                // Tab Selection
                TabSelectionView(
                    selectedTab: $selectedTab,
                    availableTabs: TeamTab.allCases
                )
                
                // Tab Content
                TabView(selection: $selectedTab) {
                    TeamOverviewTab(team: team)
                        .tag(TeamTab.overview)
                    
                    TeamAthletesTab(team: team)
                        .tag(TeamTab.athletes)
                    
                    TeamRoutineTab(team: team)
                        .tag(TeamTab.routine)
                    
                    TeamPracticeTab(team: team)
                        .tag(TeamTab.practice)
                    
                    TeamStuntsTab(team: team)
                        .tag(TeamTab.stunts)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
            }
            .navigationBarHidden(true)
        }
        .onAppear {
            viewModel.setTeam(team)
            athleteViewModel.setTeam(team)
            skillViewModel.setTeam(team)
            stuntGroupViewModel.setTeam(team)
            practiceSessionViewModel.setTeam(team)
            routineViewModel.setTeam(team)
        }
    }
}
```

### Team Overview Tab

```swift
struct TeamOverviewTab: View {
    let team: Team
    @StateObject private var analyticsService = AthleteAnalyticsService()
    @State private var teamAnalytics: TeamAnalytics?
    @State private var isLoading = false
    
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Team Statistics
                TeamStatisticsCard(team: team)
                
                // Performance Overview
                PerformanceOverviewCard(
                    analytics: teamAnalytics,
                    isLoading: isLoading
                )
                
                // Recent Activity
                RecentActivityCard(team: team)
                
                // Quick Actions
                QuickActionsCard(team: team)
            }
            .padding()
        }
        .onAppear {
            loadTeamAnalytics()
        }
    }
    
    private func loadTeamAnalytics() {
        isLoading = true
        Task {
            // Load team analytics
            isLoading = false
        }
    }
}
```

### Team Athletes Tab

```swift
struct TeamAthletesTab: View {
    let team: Team
    @EnvironmentObject var athleteViewModel: AthleteViewModel
    @State private var showingAddAthlete = false
    @State private var selectedAthlete: Athlete?
    @State private var showingAthleteAnalytics = false
    
    var body: some View {
        VStack(spacing: 0) {
            // Athletes List
            List {
                ForEach(teamAthletes, id: \.objectID) { athlete in
                    EnhancedAthleteRowView(
                        athlete: athlete,
                        onTap: {
                            selectedAthlete = athlete
                        },
                        onAnalytics: {
                            showingAthleteAnalytics = true
                        }
                    )
                }
                .onDelete(perform: deleteAthletes)
            }
            .listStyle(.plain)
            
            // Add Athlete Button
            Button("Add Athlete") {
                showingAddAthlete = true
            }
            .buttonStyle(.borderedProminent)
            .padding()
        }
        .sheet(isPresented: $showingAddAthlete) {
            AddAthleteView(team: team) {
                showingAddAthlete = false
            }
        }
        .sheet(isPresented: $showingAthleteAnalytics) {
            if let athlete = selectedAthlete {
                AthleteAnalyticsDetailView(athlete: athlete)
            }
        }
    }
    
    private var teamAthletes: [Athlete] {
        let athletes = Array(team.athletes as? Set<Athlete> ?? [])
        return athletes.sorted { ($0.name ?? "") < ($1.name ?? "") }
    }
    
    private func deleteAthletes(offsets: IndexSet) {
        for index in offsets {
            let athlete = teamAthletes[index]
            Task {
                await athleteViewModel.deleteAthlete(athlete)
            }
        }
    }
}
```

### Enhanced Athlete Row View

```swift
struct EnhancedAthleteRowView: View {
    let athlete: Athlete
    let onTap: () -> Void
    let onAnalytics: () -> Void
    
    @StateObject private var analyticsService = AthleteAnalyticsService()
    @State private var quickStats: AthleteQuickStats?
    
    var body: some View {
        HStack(spacing: 12) {
            // Athlete Avatar
            Circle()
                .fill(Color.blue.gradient)
                .frame(width: 50, height: 50)
                .overlay {
                    Text(athlete.name?.prefix(1).uppercased() ?? "?")
                        .font(.headline)
                        .foregroundColor(.white)
                }
            
            // Athlete Info
            VStack(alignment: .leading, spacing: 4) {
                Text(athlete.name ?? "Unknown")
                    .font(.headline)
                
                if let stats = quickStats {
                    Text("\(stats.totalAttempts) attempts • \(Int(stats.hitRate * 100))% hit rate")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Text("Form: \(stats.recentForm)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            Spacer()
            
            // Action Buttons
            HStack(spacing: 8) {
                Button("Analytics") {
                    onAnalytics()
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                
                Button("Edit") {
                    onTap()
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
        }
        .padding(.vertical, 8)
        .onAppear {
            loadQuickStats()
        }
    }
    
    private func loadQuickStats() {
        Task {
            // Load quick stats for athlete
        }
    }
}
```

## Team Data Service

### TeamDataService.swift

```swift
/// Service responsible for team-related data operations
@MainActor
final class TeamDataService: BaseCoreDataService {
    
    // MARK: - Cached Data
    
    private var cachedTeams: [Team] = []
    private var lastCacheTimestamp: Date?
    private let cacheValidityDuration: TimeInterval = 30.0
    
    // MARK: - Team Management
    
    /// Create a new team
    func createTeam(
        name: String,
        level: Int16,
        division: String? = nil,
        ageCategory: String? = nil,
        tier: String? = nil,
        ageDivision: String? = nil,
        sizeClass: String? = nil
    ) async throws -> Team {
        return try await performInBackgroundAndSave { context in
            let team = Team(context: context)
            team.id = UUID()
            team.name = name
            team.level = level
            team.division = division
            team.ageCategory = ageCategory
            team.tier = tier
            team.ageDivision = ageDivision
            team.sizeClass = sizeClass
            team.createdDate = Date()
            return team
        }
    }
    
    /// Update an existing team
    func updateTeam(
        _ team: Team,
        name: String? = nil,
        level: Int16? = nil,
        division: String? = nil,
        ageCategory: String? = nil,
        tier: String? = nil,
        ageDivision: String? = nil,
        sizeClass: String? = nil
    ) async throws {
        try await performInBackgroundAndSave { context in
            guard let teamInContext = try? context.existingObject(with: team.objectID) as? Team else {
                throw TeamDataServiceError.teamNotFound
            }
            
            if let name = name { teamInContext.name = name }
            if let level = level { teamInContext.level = level }
            if let division = division { teamInContext.division = division }
            if let ageCategory = ageCategory { teamInContext.ageCategory = ageCategory }
            if let tier = tier { teamInContext.tier = tier }
            if let ageDivision = ageDivision { teamInContext.ageDivision = ageDivision }
            if let sizeClass = sizeClass { teamInContext.sizeClass = sizeClass }
        }
    }
    
    /// Delete a team
    func deleteTeam(_ team: Team) async throws {
        try await performInBackgroundAndSave { context in
            guard let teamInContext = try? context.existingObject(with: team.objectID) as? Team else {
                throw TeamDataServiceError.teamNotFound
            }
            context.delete(teamInContext)
        }
    }
    
    /// Get all teams with caching
    func getAllTeams() async throws -> [Team] {
        if shouldRefreshCache() {
            return try await loadTeamsFromDatabase()
        }
        return cachedTeams
    }
    
    // MARK: - Private Methods
    
    private func shouldRefreshCache() -> Bool {
        guard let timestamp = lastCacheTimestamp else { return true }
        return Date().timeIntervalSince(timestamp) > cacheValidityDuration
    }
    
    private func loadTeamsFromDatabase() async throws -> [Team] {
        return try await performInBackground { context in
            let request: NSFetchRequest<Team> = Team.fetchRequest()
            request.sortDescriptors = [NSSortDescriptor(key: "name", ascending: true)]
            let teams = try context.fetch(request)
            
            await MainActor.run {
                self.cachedTeams = teams
                self.lastCacheTimestamp = Date()
            }
            
            return teams
        }
    }
}

enum TeamDataServiceError: LocalizedError {
    case teamNotFound
    case invalidTeamData
    
    var errorDescription: String? {
        switch self {
        case .teamNotFound:
            return "Team not found"
        case .invalidTeamData:
            return "Invalid team data"
        }
    }
}
```

## Performance Optimizations

### Caching Strategy
- 30-second cache validity for team data
- Background loading to avoid UI blocking
- Intelligent cache invalidation
- Memory-efficient data storage

### UI Responsiveness
- Smooth animations and transitions
- Real-time updates with new data
- Optimized view rendering
- Background processing for expensive operations

## Integration Points

### Athlete Management
- Team context for athlete operations
- Team size affects athlete assignments
- Team performance analytics

### Routine Management
- Team context for routine creation
- Team level affects routine requirements
- Team performance tracking

### Practice Sessions
- Team context for practice sessions
- Team performance analytics
- Session-specific team data

### Analytics System
- Team data feeds into analytics
- Team performance comparisons
- Team-level insights and recommendations

## Error Handling

### Data Validation
- Null safety for Core Data entities
- Graceful handling of missing data
- Fallback values for incomplete teams

### Error Recovery
- Clear error messages with context
- Retry mechanisms for failed operations
- User-friendly error display

## Testing Strategy

### Unit Testing
- Team creation and editing testing
- Data service testing
- Mock data validation
- Edge case handling

### Integration Testing
- End-to-end team workflow
- Core Data integration testing
- UI interaction testing
- Performance testing with large datasets

## Future Enhancements

### Planned Features
- **Team Templates**: Save and reuse team configurations
- **Advanced Analytics**: Team performance analysis
- **Export Functionality**: Team data export
- **Comparative Analysis**: Cross-team performance comparisons

### Technical Improvements
- **Real-time Collaboration**: Multiple coaches managing teams
- **Advanced Caching**: More sophisticated caching strategies
- **Performance Optimization**: Further performance improvements
- **Accessibility**: Enhanced accessibility support

## Related Topics
- [[App Interaction Diagram]] - Overall system architecture
- [[Athlete Management]] - Athlete assignment system
- [[Routine Management]] - Routine creation and editing
- [[Practice Sessions]] - Practice tracking system
- [[Analytics System]] - Performance analytics integration
- [[Stunt Group Management]] - Stunt group organization
### UI Components
- **Reusable Views**: Check `Features/SkillManagement/Views/Reusable` for existing components (e.g., `SkillRowView`) before creating new ones to avoid duplication.
- **Skill Selection**: `AthleteSkillSelectionView` handles individual athlete skill assignment.
- **Routine Script**: `RoutineScriptView` manages the team's routine difficulty checklist.
