import CoreData
import SwiftUI

// MARK: - Essential Types (minimal set to resolve compilation)
// Types moved to Core/Data/Models/PracticeSessionModels.swift

// This helper function should ideally be in a utility or ViewModel.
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
                VStack(spacing: AppConfiguration.UI.largePadding) {
                    // Check if routine exists via ViewModel
                    if viewModel.team?.routine != nil {
                        AddPracticeSessionFormContent(
                            viewModel: viewModel,
                            showingLiveTracker: $showingLiveTracker,
                            showingScoringPreview: $showingScoringPreview
                        )
                    } else {
                        AddPracticeSessionViewEmptyState()
                    }
                }
                .padding()
            }
            .navigationTitle("New Practice Session")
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
                    Button("Save Session") {
                        Task { await viewModel.saveNewSession() }
                    }
                    .disabled(viewModel.viewState.isLoading || !viewModel.isFormValid)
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
                Text(viewModel.viewState.error?.localizedDescription ?? "An unknown error occurred.")
            }
            .overlay {
                if viewModel.viewState.isLoading {
                    LoadingOverlayView(message: "Saving Session...")
                }
            }
            .onChange(of: viewModel.shouldDismissAddSession) { _, shouldDismiss in
                if shouldDismiss { dismiss() }
            }
            .fullScreenCover(isPresented: $showingLiveTracker) {
                NavigationStack {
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
}

// Separate view for the form content to handle the tab switch
struct AddPracticeSessionFormContent: View {
    @ObservedObject var viewModel: PracticeTrackerViewModel
    @Binding var showingLiveTracker: Bool
    @Binding var showingScoringPreview: Bool
    @State private var selectedTab = 0

    var body: some View {
        VStack(spacing: AppConfiguration.UI.largePadding) {
            // Context banner to differentiate from Difficulty Scoresheet
            HStack(spacing: 8) {
                Image(systemName: "play.circle.fill")
                    .font(.subheadline)
                Text("Practice Run-Thru")
                    .font(.subheadline.weight(.semibold))
                Spacer()
                Text("Recording live performance")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal)
            .padding(.vertical, AppConfiguration.UI.smallPadding)
            .background(Color.green.opacity(0.12))
            .cornerRadius(AppConfiguration.UI.smallCornerRadius)

            Picker("Mode", selection: $selectedTab) {
                Text("Skills & Mistakes").tag(0)
                Text("Execution Score").tag(1)
            }
            .pickerStyle(SegmentedPickerStyle())
            .padding(.horizontal)

            if selectedTab == 0 {
                AddPracticeSessionViewSessionDetails(
                    sessionDate: $viewModel.sessionDate,
                    focus: $viewModel.focus,
                    notes: $viewModel.notes
                )

                // NEW: Simplified Skills Attempted Section
                AddPracticeSessionViewSkillsAttempted(
                    allSkills: viewModel.allRoutineSkills,
                    selectedSkills: $viewModel.selectedSkills,
                    attemptedStuntGroups: $viewModel.attemptedStuntGroups,
                    attendanceStatuses: viewModel.attendanceStatuses
                )

                // NEW: Simplified Mistakes Section
                AddPracticeSessionViewSimpleMistakes(
                    allSkills: viewModel.allRoutineSkills,
                    allStuntGroups: viewModel.allStuntGroups,
                    attendanceStatuses: viewModel.attendanceStatuses,
                    reportedMistakes: $viewModel.reportedMistakes,
                    onAdd: { mistake in
                        if viewModel.canAddMistake(mistake) {
                            viewModel.reportedMistakes.append(mistake)
                        } else {
                            viewModel.viewState.setError(
                                PracticeSessionError.saveFailed(
                                    "This mistake has already been reported."
                                )
                            )
                        }
                    },
                    onUpdate: { updatedMistake in
                        if let index = viewModel.reportedMistakes.firstIndex(where: {
                            $0.id == updatedMistake.id
                        }) {
                            viewModel.reportedMistakes[index] = updatedMistake
                        }
                    },
                    onRemove: { mistake in
                        viewModel.removeMistake(mistake)
                    }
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
                    .cornerRadius(AppConfiguration.UI.mediumCornerRadius)
                }
                .padding(.vertical, AppConfiguration.UI.smallPadding)

                if showingScoringPreview {
                    AddPracticeSessionViewScoringPreview(
                        score: viewModel.calculatedScore ?? 0.0,
                        guidance: viewModel.scoringGuidance
                            ?? "Calculating scoring guidance..."
                    )
                }
            } else {
                ExecutionScoreInputView(scoreState: $viewModel.executionScoreState)
            }
        }
    }
}
