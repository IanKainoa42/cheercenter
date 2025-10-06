import SwiftUI
import CoreData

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
    
    // New mistake reporting system
    @State private var reportedMistakes: [MistakeReport] = []

    private var saveDisabled: Bool {
        isLoading
    }
    
    private var routine: Routine? {
        team.routine
    }
    
    private var teamAthletes: [Athlete] {
        let athletes = Array(team.athletes as? Set<Athlete> ?? [])
        return athletes.sorted { lhs, rhs in
            let lhsName = (CoreDataSafetyUtils.safeAccessRelationship { lhs.name } ?? nil) ?? ""
            let rhsName = (CoreDataSafetyUtils.safeAccessRelationship { rhs.name } ?? nil) ?? ""
            return lhsName < rhsName
        }
    }

    private var allRoutineSkills: [Skill] {
        guard let routine = routine else { return [] }
        let skills = Array(routine.skills as? Set<Skill> ?? [])
        return skills.sorted { ($0.name ?? "") < ($1.name ?? "") }
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    if routine != nil {
                        AddPracticeSessionViewSessionDetails(sessionDate: $sessionDate)
                        AddPracticeSessionViewAttendance(
                            athletes: teamAthletes,
                            attendanceStatuses: $attendanceStatuses
                        )
                        AddPracticeSessionViewMistakeReporting(
                            allSkills: allRoutineSkills,
                            attendanceStatuses: $attendanceStatuses,
                            onAdd: { mistake in
                                reportedMistakes.append(mistake)
                            }
                        )
                        AddPracticeSessionViewReportedMistakes(
                            reportedMistakes: reportedMistakes,
                            onRemove: { mistake in
                                removeMistake(mistake)
                            }
                        )
                        
                        if showingScoringPreview {
                            AddPracticeSessionViewScoringPreview(
                                score: scoringEngine.currentScore,
                                guidance: scoringEngine.scoringGuidance
                            )
                        }
                    } else {
                        AddPracticeSessionViewEmptyState()
                    }
                }
                .padding()
            }
            .navigationTitle("Log Run-thru")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save Run-thru") {
                        saveSession()
                    }
                    .disabled(saveDisabled)
                    .fontWeight(.semibold)
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(showingScoringPreview ? "Hide Score" : "Show Score") {
                        showingScoringPreview.toggle()
                    }
                }
            }
            .onAppear {
                initializeAttendanceStatuses()
                scoringEngine.scoreRoutine(for: team)
            }
            .alert("Error", isPresented: $showingErrorAlert) {
                Button("OK") {
                    errorMessage = nil
                    showingErrorAlert = false
                }
            } message: {
                Text(errorMessage ?? "")
            }
        }
    }

    private func initializeAttendanceStatuses() {
        var updated: [NSManagedObjectID: AttendanceStatus] = attendanceStatuses
        for athlete in teamAthletes {
            if updated[athlete.objectID] == nil {
                updated[athlete.objectID] = .present
            }
        }
        attendanceStatuses = updated
    }

    private func removeMistake(_ mistake: MistakeReport) {
        reportedMistakes.removeAll { $0.id == mistake.id }
    }
    
    
    private func saveSession() {
        guard routine != nil else { return }

        isLoading = true
        errorMessage = nil
        
        Task {
            await viewModel.createSession(
                for: team,
                context: viewContext,
                sessionDate: sessionDate,
                skillPerformances: reportedMistakes.map { mistake in
                    SkillPerformanceData(
                        skill: mistake.skill,
                        athlete: mistake.athlete,
                        status: mistake.mistakeType,
                        deduction: mistake.deduction,
                        notes: ""
                    )
                }
            )
            
            await MainActor.run {
                isLoading = false
                dismiss()
            }
        }
    }
    
}

#Preview {
    let context = PersistenceController.preview.container.viewContext
    let team = Team(context: context)
    team.name = "Sample Team"
    team.level = 1
    team.createdDate = Date()
    
    return AddPracticeSessionView(team: team)
        .environmentObject(PracticeSessionViewModel())
        .environment(\.managedObjectContext, context)
}
