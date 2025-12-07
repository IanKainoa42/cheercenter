import CoreData
import SwiftUI

// MARK: - Add Practice Session Content View

struct AddPracticeSessionContentView: View {
    let routine: Routine?
    let teamAthletes: [Athlete]
    let allRoutineSkills: [Skill]
    let availableSections: [String]

    @Binding var sessionDate: Date
    @Binding var runThruType: RunThruType
    @Binding var selectedSections: Set<String>
    @Binding var attendanceStatuses: [Athlete: AttendanceStatus]
    @Binding var excludedSkills: [Athlete: Set<Skill>]
    @Binding var reportedMistakes: [PartialMistakeReport]
    @Binding var showingScoringPreview: Bool

    let onAddMistake: (PartialMistakeReport) -> Void
    let onRemoveMistake: (PartialMistakeReport) -> Void
    let scoringEngine: RoutineScoringEngine
    let dismiss: () -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    if routine != nil {
                        AddPracticeSessionViewRunThruType(
                            runThruType: $runThruType,
                            availableSections: availableSections,
                            selectedSections: $selectedSections
                        )
                        AddPracticeSessionViewSessionDetails(sessionDate: $sessionDate)
                        AddPracticeSessionViewAttendance(
                            athletes: teamAthletes,
                            attendanceStatuses: $attendanceStatuses,
                            excludedSkills: $excludedSkills,
                            allSkills: allRoutineSkills
                        )
                        AddPracticeSessionViewMistakeReporting(
                            allSkills: allRoutineSkills,
                            attendanceStatuses: $attendanceStatuses,
                            onAdd: { mistake in
                                // Convert MistakeReport to PartialMistakeReport
                                let skill = mistake.skill
                                var partial = PartialMistakeReport(
                                    skill: skill, timestamp: Date())
                                partial.mistakeType = mistake.mistakeType
                                partial.athlete = mistake.athlete
                                partial.stuntGroup = mistake.stuntGroup
                                onAddMistake(partial)
                            }
                        )
                        AddPracticeSessionViewReportedMistakes(
                            reportedMistakes: reportedMistakes,
                            attendanceStatuses: attendanceStatuses,
                            onRemove: onRemoveMistake,
                            onUpdate: { updatedMistake in
                                if let index = reportedMistakes.firstIndex(where: {
                                    $0.id == updatedMistake.id
                                }) {
                                    reportedMistakes[index] = updatedMistake
                                }
                            }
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
