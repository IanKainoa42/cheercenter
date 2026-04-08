# Practice Sessions System Architecture

*Last Updated: 2025-01-27*
*Current Implementation: Enhanced Practice Tracking with Mistake Reporting, Analytics, and Simplified Service Layer*

## Overview

The Practice Sessions system provides comprehensive practice tracking capabilities including attendance management, skill performance recording, mistake reporting, and detailed analytics. The system integrates seamlessly with the scoring and analytics systems to provide coaches with actionable insights.

## Architecture Components

### Core Practice Session Files

```
Features/PracticeSessions/
├── Views/
│   ├── AddPracticeSessionView.swift
│   ├── AddPracticeSessionView/
│   │   ├── AddPracticeSessionContentView.swift
│   │   └── AddPracticeSessionView+Models.swift
│   ├── PracticeTrackerView.swift
│   ├── PracticeSessionDetailView.swift
│   └── PracticeSessionListView.swift
├── ViewModels/
│   └── PracticeSessionViewModel.swift
└── Data/
    ├── PracticeAnalytics.swift
    └── PracticeSessionModels.swift
```

### Service Layer

```
Core/Services/
├── PracticeSessionService.swift
└── Protocols/
    └── DataServiceProtocol.swift
```

## Core Data Integration

### Practice Session Entity

```swift
// PracticeSession entity properties
- id: UUID (primary identifier)
- date: Date (session date)
- focus: String (optional focus area)
- notes: String (optional notes)
- team: Team (relationship)
- routine: Routine (optional relationship)
- performances: Set<SkillPerformance> (one-to-many relationship)
```

### Skill Performance Entity

```swift
// SkillPerformance entity properties
- id: UUID (primary identifier)
- status: String (hit/miss/not attempted)
- deduction: Double (deduction amount)
- skill: Skill (relationship)
- athlete: Athlete (relationship)
- stuntGroup: StuntGroup (optional relationship)
- session: PracticeSession (relationship)
- displaySkillName: String (cached skill name)
```

## Practice Session Models

### AddPracticeSessionView+Models.swift

```swift
/// Attendance status for athletes
enum AttendanceStatus: String, CaseIterable, Codable {
    case present = "present"
    case absent = "absent"
    case injured = "injured"
    case excused = "excused"
}

/// Run-through type for practice sessions
enum RunThruType: String, CaseIterable, Codable {
    case fullOut = "fullOut"
    case tumblingOnly = "tumblingOnly"
    case stuntsOnly = "stuntsOnly"
    case sectionsSelect = "sectionsSelect"
}

/// Mistake reporting system
struct MistakeReport: Identifiable, Codable {
    let id = UUID()
    let skillName: String
    let athleteName: String
    let mistakeType: String
    let description: String
    let timestamp: Date
}

/// Skill performance data for session creation
struct SkillPerformanceData: Codable {
    let skillId: NSManagedObjectID
    let athleteId: NSManagedObjectID?
    let stuntGroupId: NSManagedObjectID?
    let status: String
    let deduction: Double
}
```

## Practice Session Creation

### AddPracticeSessionView.swift

```swift
struct AddPracticeSessionView: View {
    let team: Team
    @EnvironmentObject var viewModel: PracticeSessionViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    
    @StateObject private var scoringEngine = RoutineScoringEngine()
    @State private var sessionDate = Date()
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var showingErrorAlert = false
    @State private var showingScoringPreview = false
    @State private var attendanceStatuses: [NSManagedObjectID: AttendanceStatus] = [:]
    @State private var runThruType: RunThruType = .fullOut
    @State private var selectedSections: Set<String> = []
    
    // New mistake reporting system
    @State private var reportedMistakes: [MistakeReport] = []
    
    var body: some View {
        NavigationStack {
            AddPracticeSessionContentView(
                team: team,
                sessionDate: $sessionDate,
                runThruType: $runThruType,
                selectedSections: $selectedSections,
                attendanceStatuses: $attendanceStatuses,
                reportedMistakes: $reportedMistakes,
                onSave: saveSession
            )
        }
    }
}
```

### Practice Session Content View

```swift
struct AddPracticeSessionContentView: View {
    let team: Team
    @Binding var sessionDate: Date
    @Binding var runThruType: RunThruType
    @Binding var selectedSections: Set<String>
    @Binding var attendanceStatuses: [NSManagedObjectID: AttendanceStatus]
    @Binding var reportedMistakes: [MistakeReport]
    let onSave: () -> Void
    
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Session Date Picker
                SessionDatePicker(date: $sessionDate)
                
                // Run-through Type Selection
                RunThruTypeSelector(
                    runThruType: $runThruType,
                    selectedSections: $selectedSections,
                    availableSections: availableSections
                )
                
                // Attendance Management
                AttendanceManager(
                    team: team,
                    attendanceStatuses: $attendanceStatuses
                )
                
                // Mistake Reporting
                MistakeReportingSection(
                    reportedMistakes: $reportedMistakes,
                    team: team
                )
                
                // Save Button
                SaveSessionButton(
                    isLoading: isLoading,
                    onSave: onSave
                )
            }
            .padding()
        }
    }
}
```

## Practice Session ViewModel

### PracticeSessionViewModel.swift

```swift
@MainActor
final class PracticeSessionViewModel: BaseViewModelImpl {
    @Published var showingAddSession = false
    @Published var sessionDate = Date()
    @Published var focus = ""
    @Published var notes = ""
    @Published var lastCreatedSessionID: NSManagedObjectID?
    
    func prepareForNewSession(defaultFocus: String? = nil) {
        sessionDate = Date()
        focus = defaultFocus ?? ""
        notes = ""
        clearError()
        showingAddSession = true
    }
    
    func createSession(
        for team: Team,
        context: NSManagedObjectContext,
        sessionDate: Date,
        skillPerformances: [SkillPerformanceData]
    ) async {
        await performCoreDataOperationAndSave(
            operation: { backgroundContext in
                // Create practice session
                let session = PracticeSession(context: backgroundContext)
                session.id = UUID()
                session.date = sessionDate
                session.team = backgroundContext.object(with: team.objectID) as? Team
                
                // Create skill performances
                for performanceData in skillPerformances {
                    let performance = SkillPerformance(context: backgroundContext)
                    performance.id = UUID()
                    performance.status = performanceData.status
                    performance.deduction = performanceData.deduction
                    performance.session = session
                    
                    // Set skill relationship
                    if let skill = try? backgroundContext.existingObject(with: performanceData.skillId) as? Skill {
                        performance.skill = skill
                        performance.displaySkillName = skill.name ?? "Unknown Skill"
                    }
                    
                    // Set athlete relationship
                    if let athleteId = performanceData.athleteId,
                       let athlete = try? backgroundContext.existingObject(with: athleteId) as? Athlete {
                        performance.athlete = athlete
                    }
                    
                    // Set stunt group relationship
                    if let stuntGroupId = performanceData.stuntGroupId,
                       let stuntGroup = try? backgroundContext.existingObject(with: stuntGroupId) as? StuntGroup {
                        performance.stuntGroup = stuntGroup
                    }
                }
                
                return session
            },
            onSuccess: { session in
                self.lastCreatedSessionID = session.objectID
                self.showingAddSession = false
            }
        )
    }
}
```

## Practice Analytics

### PracticeAnalytics.swift

```swift
/// Comprehensive practice analytics system
public struct PracticeAnalytics {
    
    /// Overall practice session totals
    public struct Totals: Sendable {
        public let attempts: Int
        public let totalDeduction: Double
        public let majorFaults: Int
        public let hitRate: Double
        public let averageDeduction: Double
        public let notAttempted: Int
    }
    
    /// Skill-specific performance summary
    public struct SkillSummary: Identifiable, Sendable {
        public let id = UUID()
        public let skillName: String
        public let attempts: Int
        public let hits: Int
        public let hitRate: Double
        public let averageDeduction: Double
        public let majorFaults: Int
    }
    
    /// Athlete-specific performance summary
    public struct AthleteSummary: Identifiable, Sendable {
        public let id = UUID()
        public let athleteName: String
        public let attempts: Int
        public let hits: Int
        public let hitRate: Double
        public let averageDeduction: Double
        public let workload: Int
    }
    
    /// Performance record for individual skills
    public struct SkillPerformanceRecord: Identifiable, Sendable {
        public let id = UUID()
        public let skillName: String
        public let athleteName: String?
        public let stuntGroupName: String?
        public let status: String
        public let deduction: Double
        public let timestamp: Date
    }
}
```

## Practice Tracker View

### PracticeTrackerView.swift

```swift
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
    
    // Cached analytics data
    @State private var cachedTotals: PracticeAnalytics.Totals?
    @State private var cachedTopSkillIssues: [PracticeAnalytics.SkillSummary] = []
    @State private var cachedAthleteLoads: [PracticeAnalytics.AthleteSummary] = []
    @State private var lastSessionCount = 0
    @State private var isCalculating = false
    
    // Task cancellation for async operations
    @State private var analyticsTask: Task<Void, Never>?
    
    var body: some View {
        NavigationStack {
            VStack {
                if sessions.isEmpty {
                    EmptyPracticeSessionsView {
                        practiceSessionViewModel.prepareForNewSession()
                    }
                } else {
                    PracticeSessionsList(
                        sessions: Array(sessions),
                        onSessionSelected: { session in
                            selectedSession = session
                            showingSessionDetail = true
                        },
                        onSessionDeleted: { session in
                            sessionPendingDeletion = session
                            showingDeleteAlert = true
                        }
                    )
                    
                    // Analytics Summary
                    PracticeAnalyticsSummary(
                        totals: cachedTotals,
                        topSkillIssues: cachedTopSkillIssues,
                        athleteLoads: cachedAthleteLoads,
                        isCalculating: isCalculating
                    )
                }
            }
            .navigationTitle("Practice Sessions")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Add Session") {
                        practiceSessionViewModel.prepareForNewSession()
                    }
                }
            }
            .sheet(isPresented: $practiceSessionViewModel.showingAddSession) {
                AddPracticeSessionView(team: team)
            }
            .sheet(isPresented: $showingSessionDetail) {
                if let session = selectedSession {
                    PracticeSessionDetailView(session: session)
                }
            }
            .onAppear {
                loadAnalyticsAsync()
            }
            .onChange(of: sessions.count) { _, newCount in
                if newCount != lastSessionCount {
                    lastSessionCount = newCount
                    loadAnalyticsAsync()
                }
            }
        }
    }
}
```

## Practice Session Detail View

### PracticeSessionDetailView.swift

```swift
struct PracticeSessionDetailView: View {
    @ObservedObject var session: PracticeSession
    
    @Environment(\.managedObjectContext) private var viewContext
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var skillViewModel: SkillViewModel
    @EnvironmentObject var stuntGroupViewModel: StuntGroupViewModel
    
    @State private var selectedSkillForAssignment: Skill?
    @State private var showingAssignmentSheet = false
    
    // Cached analytics to avoid recomputing expensive operations
    @State private var cachedRecords: [SkillPerformanceRecord] = []
    @State private var cachedTotals: PracticeAnalytics.Totals?
    @State private var cachedSkillSummaries: [PracticeAnalytics.SkillSummary] = []
    @State private var isLoadingAnalytics = false
    
    // Task cancellation for async operations
    @State private var analyticsTask: Task<Void, Never>?
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    // Session Header
                    SessionHeaderView(session: session)
                    
                    // Performance Summary
                    PerformanceSummaryView(
                        totals: cachedTotals,
                        skillSummaries: cachedSkillSummaries,
                        isLoading: isLoadingAnalytics
                    )
                    
                    // Performance Records
                    PerformanceRecordsView(
                        records: cachedRecords,
                        onSkillSelected: { skill in
                            selectedSkillForAssignment = skill
                            showingAssignmentSheet = true
                        }
                    )
                    
                    // Archived Performances
                    if !archivedPerformances.isEmpty {
                        ArchivedPerformancesView(performances: archivedPerformances)
                    }
                }
                .padding()
            }
            .navigationTitle("Practice Session")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .fontWeight(.bold)
                }
            }
            .sheet(isPresented: $showingAssignmentSheet) {
                if let skill = selectedSkillForAssignment {
                    SkillAssignmentView(skill: skill, team: session.team!)
                }
            }
            .onAppear {
                loadAnalyticsAsync()
            }
        }
    }
}
```

## Mistake Reporting System

### Enhanced Mistake Tracking

```swift
struct MistakeReportingSection: View {
    @Binding var reportedMistakes: [MistakeReport]
    let team: Team
    
    @State private var showingAddMistake = false
    @State private var newMistake = MistakeReport(
        skillName: "",
        athleteName: "",
        mistakeType: "",
        description: "",
        timestamp: Date()
    )
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Mistake Reports")
                    .font(.headline)
                Spacer()
                Button("Add Mistake") {
                    showingAddMistake = true
                }
                .buttonStyle(.bordered)
            }
            
            if reportedMistakes.isEmpty {
                Text("No mistakes reported for this session")
                    .font(.caption)
                    .foregroundColor(.secondary)
            } else {
                ForEach(reportedMistakes) { mistake in
                    MistakeReportRow(mistake: mistake) {
                        reportedMistakes.removeAll { $0.id == mistake.id }
                    }
                }
            }
        }
        .sheet(isPresented: $showingAddMistake) {
            AddMistakeReportView(
                mistake: $newMistake,
                team: team,
                onSave: {
                    reportedMistakes.append(newMistake)
                    newMistake = MistakeReport(
                        skillName: "",
                        athleteName: "",
                        mistakeType: "",
                        description: "",
                        timestamp: Date()
                    )
                    showingAddMistake = false
                }
            )
        }
    }
}
```

## Performance Optimizations

### Caching Strategy
- Cached analytics data to avoid recomputation
- Background loading for expensive operations
- Intelligent cache invalidation
- Memory-efficient data storage

### Background Processing
- Analytics calculations in background contexts
- Async/await patterns for non-blocking operations
- Progress indicators for long-running calculations
- Task cancellation for interrupted operations

### UI Responsiveness
- Loading states during calculations
- Smooth animations and transitions
- Real-time updates with new data
- Optimized view rendering

## Integration Points

### Team Management
- Team context for practice sessions
- Team size affects attendance tracking
- Team performance analytics

### Athlete Management
- Athlete assignments affect performance tracking
- Individual athlete analytics
- Performance history tracking

### Scoring System
- Practice data feeds into scoring analytics
- Performance trends affect scoring recommendations
- Comparative analysis across sessions

### Analytics System
- Practice data feeds into athlete analytics
- Performance tracking over time
- Trend analysis and insights

## Error Handling

### Data Validation
- Null safety for Core Data entities
- Graceful handling of missing data
- Fallback values for incomplete sessions

### Error Recovery
- Clear error messages with context
- Retry mechanisms for failed operations
- User-friendly error display

## Testing Strategy

### Unit Testing
- Practice session creation testing
- Analytics calculation testing
- Mock data validation
- Edge case handling

### Integration Testing
- End-to-end practice workflow
- Core Data integration testing
- UI interaction testing
- Performance testing with large datasets

## Future Enhancements

### Planned Features
- **Video Integration**: Attach videos to practice sessions
- **Advanced Analytics**: Machine learning insights
- **Export Functionality**: Practice data export
- **Comparative Analysis**: Cross-session performance comparisons

### Technical Improvements
- **Real-time Updates**: Live practice tracking
- **Advanced Caching**: More sophisticated caching strategies
- **Performance Optimization**: Further performance improvements
- **Accessibility**: Enhanced accessibility support

## Related Topics
- [[App Interaction Diagram]] - Overall system architecture
- [[Analytics System]] - Performance analytics integration
- [[Scoring System]] - Routine scoring integration
- [[Athlete Management]] - Athlete assignment system
- [[Team Management]] - Team context and management
