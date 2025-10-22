import CoreData
import SwiftUI

/// A view for creating a new stunt group for a given team.
struct AddStuntGroupView: View {
    @StateObject private var viewModel: AddStuntGroupViewModel
    @Environment(\.dismiss) private var dismiss
    
    // Alert state, driven by the ViewModel's viewState
    @State private var alertMessage: String?
    @State private var isShowingAlert = false
    
    init(team: Team) {
        // The StuntGroupViewModel is expected to be in the environment.
        // This initializer is a placeholder for how it would be constructed.
        // In a real app, you would likely pass the environment object.
        let stuntGroupVM = StuntGroupViewModel()
        stuntGroupVM.setTeam(team)
        
        _viewModel = StateObject(wrappedValue: AddStuntGroupViewModel(
            team: team,
            stuntGroupViewModel: stuntGroupVM
        ))
    }
    
    var body: some View {
        NavigationStack {
            Form {
                StuntPositionPickersView(
                    athletes: viewModel.availableAthletes,
                    assignmentState: viewModel.stuntGroupState,
                    safeAthlete: viewModel.athlete(for:)
                )
            }
            .navigationTitle("New Stunt Group")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbarContent }
            .onChange(of: viewModel.viewState) { _, newState in
                handleViewStateChange(newState)
            }
            .alert("Attention", isPresented: $isShowingAlert, presenting: alertMessage) { message in
                Button("OK") {
                    // Reset the state to idle after the user dismisses the alert
                    if case .saveError = viewModel.viewState {
                        viewModel.viewState = .idle
                    }
                }
            } message: { message in
                Text(message)
            }
        }
    }
    
    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button("Cancel") {
                dismiss()
            }
        }
        
        ToolbarItem(placement: .confirmationAction) {
            Button(action: saveStuntGroup) {
                if viewModel.viewState == .saving {
                    ProgressView()
                        .tint(.white)
                } else {
                    Text("Save")
                }
            }
            .disabled(viewModel.viewState == .saving || !viewModel.isFormValid)
        }
    }
    
    /// Handles changes in the ViewModel's state to show alerts.
    private func handleViewStateChange(_ newState: StuntGroupFormViewState) {
        switch newState {
        case .validationError(let message), .saveError(let message), .dataIntegrityError(let message):
            self.alertMessage = message
            self.isShowingAlert = true
        case .idle, .saving:
            self.isShowingAlert = false
            self.alertMessage = nil
        }
    }
    
    /// Initiates the save operation in the ViewModel.
    private func saveStuntGroup() {
        Task {
            if await viewModel.createStuntGroup() {
                dismiss()
            }
        }
    }
}

#Preview {
    let context = PersistenceController.preview.container.viewContext
    let team = Team(context: context)
    team.name = "Preview Team"
    
    let athlete1 = Athlete(context: context)
    athlete1.name = "Flyer Athlete"
    athlete1.team = team
    
    let stuntGroupVM = StuntGroupViewModel()
    stuntGroupVM.setTeam(team)
    
    return AddStuntGroupView(team: team)
        .environment(\.managedObjectContext, context)
        .environmentObject(stuntGroupVM)
}