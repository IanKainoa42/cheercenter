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
    @Binding var selectedSkills: Set<Skill>
    @Binding var attemptedStuntGroups: [Skill: Set<StuntGroup>]
    @Binding var attendanceStatuses: [Athlete: AttendanceStatus]
    @Binding var excludedSkills: [Athlete: Set<Skill>]
    @Binding var reportedMistakes: [PartialMistakeReport]
    @Binding var showingScoringPreview: Bool

    let onAddMistake: (PartialMistakeReport) -> Void
    let onUpdateMistake: (PartialMistakeReport) -> Void
    let onRemoveMistake: (PartialMistakeReport) -> Void
    let scoringEngine: RoutineScoringEngine
    let dismiss: () -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    if routine != nil {
                        AddPracticeSessionViewSessionDetails(sessionDate: $sessionDate)

                        // NEW: Simplified Skills Attempted Section
                        AddPracticeSessionViewSkillsAttempted(
                            allSkills: allRoutineSkills,
                            selectedSkills: $selectedSkills,
                            attemptedStuntGroups: $attemptedStuntGroups
                        )

                        // NEW: Simplified Mistakes Section
                        AddPracticeSessionViewSimpleMistakes(
                            allSkills: allRoutineSkills,
                            allStuntGroups: routine?.team?.stuntGroups?.allObjects as? [StuntGroup]
                                ?? [],
                            attendanceStatuses: attendanceStatuses,
                            reportedMistakes: $reportedMistakes,
                            onAdd: onAddMistake,
                            onUpdate: onUpdateMistake,
                            onRemove: onRemoveMistake
                        )

                        AddPracticeSessionViewAttendance(
                            athletes: teamAthletes,
                            attendanceStatuses: $attendanceStatuses,
                            excludedSkills: $excludedSkills,
                            allSkills: allRoutineSkills
                        )

                        if showingScoringPreview {
                            AddPracticeSessionViewScoringPreview(
                                score: scoringEngine.currentScore?.totalScore ?? 0.0,
                                guidance: scoringEngine.scoringGuidance.first?.message
                                    ?? "No guidance available"
                            )
                        }
                    } else {
                        EmptyStateView(
                            systemImage: "exclamationmark.triangle",
                            title: "No Routine Found",
                            message: "This team doesn't have a routine set up yet. Please create a routine before recording practice sessions."
                        )
                    }
                }
                .padding()
            }
            .navigationTitle("Log Practice Session")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Log Session") {
                        // Save logic will be handled by parent
                    }
                    .fontWeight(.bold)
                    .disabled(routine == nil)
                }
            }
        }
        .interactiveDismissDisabled()
    }
}
