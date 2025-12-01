import CoreData
import SwiftUI

// MARK: - Add Practice Session Content View

struct AddPracticeSessionContentView: View {
    let routine: NSManagedObject?
    let teamAthletes: [NSManagedObject]
    let allRoutineSkills: [NSManagedObject]
    let availableSections: [String]

    @Binding var sessionDate: Date
    @Binding var runThruType: RunThruType
    @Binding var selectedSections: Set<String>
    @Binding var attendanceStatuses: [NSManagedObjectID: AttendanceStatus]
    @Binding var excludedSkills: [NSManagedObjectID: Set<NSManagedObjectID>]
    @Binding var reportedMistakes: [MistakeReport]
    @Binding var showingScoringPreview: Bool

    let onAddMistake: (MistakeReport) -> Void
    let onRemoveMistake: (MistakeReport) -> Void
    let scoringEngine: RoutineScoringEngine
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
                            attendanceStatuses: $attendanceStatuses,
                            excludedSkills: $excludedSkills,
                            allSkills: allRoutineSkills as? [Skill] ?? []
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
                                score: scoringEngine.currentScore?.totalScore ?? 0.0,
                                guidance: scoringEngine.scoringGuidance.first?.message
                                    ?? "No guidance available"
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
