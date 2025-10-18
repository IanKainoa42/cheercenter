import SwiftUI
import CoreData

// MARK: - Add Practice Session Content View

struct AddPracticeSessionContentView: View {
    let routine: Routine?
    let teamAthletes: [Athlete]
    let allRoutineSkills: [Skill]
    let availableSections: [String]
    
    @Binding var sessionDate: Date
    @Binding var runThruType: RunThruType
    @Binding var selectedSections: Set<String>
    @Binding var attendanceStatuses: [NSManagedObjectID: AttendanceStatus]
    @Binding var reportedMistakes: [ReportedMistake]
    @Binding var showingScoringPreview: Bool
    
    let onAddMistake: (ReportedMistake) -> Void
    let onRemoveMistake: (ReportedMistake) -> Void
    let scoringEngine: ScoringEngine
    let dismiss: () -> Void
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    if routine != nil {
                        AddPracticeSessionViewSessionDetails(sessionDate: $sessionDate)
                        AddPracticeSessionViewRunThruType(
                            runThruType: $runThruType,
                            availableSections: availableSections,
                            selectedSections: $selectedSections
                        )
                        AddPracticeSessionViewAttendance(
                            athletes: teamAthletes,
                            attendanceStatuses: $attendanceStatuses
                        )
                        AddPracticeSessionViewMistakeReporting(
                            allSkills: allRoutineSkills,
                            attendanceStatuses: $attendanceStatuses,
                            onAdd: onAddMistake
                        )
                        AddPracticeSessionViewReportedMistakes(
                            reportedMistakes: reportedMistakes,
                            onRemove: onRemoveMistake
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
                    Button("Save") {
                        // Save logic will be handled by parent
                    }
                    .disabled(routine == nil)
                }
            }
        }
    }
}
