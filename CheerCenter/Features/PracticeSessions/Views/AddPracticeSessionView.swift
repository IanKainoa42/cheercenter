import CoreData
import SwiftUI

// MARK: - Essential Types (minimal set to resolve compilation)
// Types moved to Core/Data/Models/PracticeSessionModels.swift

// This helper function should ideally be in a utility or ViewModel, not directly in a View file.
// It also uses NSManagedObject, which could be more type-safe.
// It should be moved to a more appropriate location, e.g., StuntGroup+Helpers.swift or StuntGroupViewModel.
func getStuntGroupMembers(_ group: StuntGroup) -> [Athlete] {
    var members: [Athlete] = []
    if let flyer = group.flyer { members.append(flyer) }
    if let spotter = group.spotter { members.append(spotter) }
    if let mainBase = group.mainBase { members.append(mainBase) }
    if let sideBase = group.sideBase { members.append(sideBase) }
    if let frontSpot = group.frontSpot { members.append(frontSpot) }
    return members
}

// MARK: - View Components
// Note: All view components have been moved to separate extension files
// to improve code organization and maintainability.

struct AddPracticeSessionView: View {
    @ObservedObject var viewModel: PracticeTrackerViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    @State private var showingScoringPreview = false
    @State private var showingLiveTracker = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    // Check if routine exists via ViewModel
                    if viewModel.team?.routine != nil {
                        AddPracticeSessionViewSessionDetails(sessionDate: $viewModel.sessionDate)
                        RunThruSkillSelectionView(
                            allSkills: viewModel.allRoutineSkills,
                            selectedSkills: $viewModel.selectedSkills
                        )
                        AddPracticeSessionViewRunThruType(
                            runThruType: $viewModel.runThruType,
                            availableSections: viewModel.availableSections,
                            selectedSections: $viewModel.selectedSections
                        )
                        AddPracticeSessionViewAttendance(
                            athletes: viewModel.teamAthletes,
                            attendanceStatuses: $viewModel.attendanceStatuses,
                            excludedSkills: $viewModel.excludedSkills,
                            allSkills: viewModel.allRoutineSkills
                        )

                        // Live Track Button
                        Button {
                            showingLiveTracker = true
                        } label: {
                            HStack {
                                Image(systemName: "play.circle.fill")
                                Text("Live Track Routine")
                                    .fontWeight(.semibold)
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.green)
                            .foregroundColor(.white)
                            .cornerRadius(10)
                        }
                        .padding(.vertical, 8)

                        AddPracticeSessionViewMistakeReporting(
                            allSkills: viewModel.allRoutineSkills,
                            attendanceStatuses: $viewModel.attendanceStatuses,
                            onAdd: { mistake in
                                // Convert MistakeReport to PartialMistakeReport
                                let partial = PartialMistakeReport(
                                    skill: mistake.skill as! Skill,
                                    timestamp: Date()
                                )
                                // Set the details since this is from manual reporting (already complete)
                                var mutablePartial = partial
                                mutablePartial.mistakeType = mistake.mistakeType
                                mutablePartial.athlete = mistake.athlete
                                mutablePartial.stuntGroup = mistake.stuntGroup

                                if viewModel.canAddMistake(mutablePartial) {
                                    viewModel.reportedMistakes.append(mutablePartial)
                                } else {
                                    viewModel.viewState.setError(
                                        "This mistake has already been reported for this skill/athlete combination."
                                    )
                                }
                            }
                        )
                        AddPracticeSessionViewReportedMistakes(
                            reportedMistakes: viewModel.reportedMistakes,
                            attendanceStatuses: viewModel.attendanceStatuses,
                            onRemove: { mistake in
                                viewModel.removeMistake(mistake)
                            },
                            onUpdate: { updatedMistake in
                                if let index = viewModel.reportedMistakes.firstIndex(where: {
                                    $0.id == updatedMistake.id
                                }) {
                                    viewModel.reportedMistakes[index] = updatedMistake
                                }
                            }
                        )

                        if showingScoringPreview {
                            AddPracticeSessionViewScoringPreview(
                                score: viewModel.calculatedScore ?? 0.0,
                                guidance: viewModel.scoringGuidance
                                    ?? "Calculating scoring guidance..."
                            )
                        }
                    } else {
                        AddPracticeSessionViewEmptyState()
                    }
                }
                .padding()
            }
            .navigationTitle("Log Run-thru")
            #if os(iOS)
                .navigationBarTitleDisplayMode(.large)
            #endif
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    Button("Save Run-thru") {
                        Task { await viewModel.saveNewSession() }
                    }
                    .disabled(viewModel.isSavingSession || !viewModel.isFormValid)
                    .fontWeight(.semibold)
                }
            }
            .onAppear {
                viewModel.initializeAttendanceStatuses()
                Task {
                    await viewModel.calculateScore()
                }
            }
            .alert("Error", isPresented: $viewModel.viewState.showingError) {
                Button("OK") { viewModel.viewState.clearError() }
            } message: {
                Text(viewModel.viewState.errorMessage ?? "An unknown error occurred.")
            }
            .overlay {
                if viewModel.isSavingSession {
                    LoadingOverlayView(message: "Saving Session...")
                }
            }
            .onChange(of: viewModel.shouldDismissAddSession) { shouldDismiss in
                if shouldDismiss { dismiss() }
            }
            .sheet(isPresented: $showingLiveTracker) {
                if let routine = viewModel.team?.routine {
                    LiveRoutineControlBoardView(
                        routine: routine,
                        attendanceStatuses: viewModel.attendanceStatuses
                    ) { partialMistakes in
                        // Add ALL mistakes including incomplete ones
                        // Complete mistakes will have full details
                        // Incomplete mistakes will show as "Details pending" in the log
                        viewModel.reportedMistakes.append(contentsOf: partialMistakes)
                    }
                }
            }
        }
    }
}

#Preview {
    let context = PersistenceController.preview.container.viewContext
    let team = Team(context: context)
    team.id = UUID()
    team.name = "Sample Team"
    team.level = 1
    team.createdDate = Date()

    let viewModel = PracticeTrackerViewModel(coreDataService: BaseCoreDataService(context: context))
    viewModel.setTeam(team)

    return AddPracticeSessionView(viewModel: viewModel)
        .environment(\.managedObjectContext, context)
}
