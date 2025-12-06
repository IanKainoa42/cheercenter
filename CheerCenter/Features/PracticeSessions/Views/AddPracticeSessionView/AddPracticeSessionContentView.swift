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
                            onAdd: { mistake in
                                // Convert MistakeReport to PartialMistakeReport
                                if let skill = mistake.skill as? Skill {
                                    var partial = PartialMistakeReport(skill: skill)
                                    partial.mistakeType = mistake.mistakeType
                                    partial.athlete = mistake.athlete
                                    partial.stuntGroup = mistake.stuntGroup
                                    onAddMistake(partial)
                                }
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
