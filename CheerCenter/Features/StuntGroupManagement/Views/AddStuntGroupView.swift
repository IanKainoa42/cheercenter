import CoreData
import SwiftUI

/// A view for creating a new stunt group for a given team.
struct AddStuntGroupView: View {
    @StateObject private var viewModel: AddStuntGroupViewModel
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var stuntGroupViewModel: StuntGroupViewModel
    
    init(team: Team, stuntGroupViewModel: StuntGroupViewModel) {
        _viewModel = StateObject(wrappedValue: AddStuntGroupViewModel(
            team: team,
            stuntGroupViewModel: stuntGroupViewModel
        ))
    }
    
    var body: some View {
        NavigationStack {
            Form {
                StuntPositionPickersView(
                    athletes: viewModel.availableAthletes,
                    assignment: Binding<NSManagedObject?>(
                        get: {
                            guard let flyerId = viewModel.stuntGroupState.selectedFlyerId else { return nil }
                            return viewModel.athlete(for: flyerId)
                        },
                        set: { athlete in
                            viewModel.stuntGroupState.selectedFlyerId = athlete?.objectID
                        }
                    )
                )
            }
            .navigationTitle("New Stunt Group")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbarContent }
            .onChange(of: viewModel.shouldDismiss) { shouldDismiss in
                if shouldDismiss {
                    dismiss()
                }
            }
            .alert("Attention", isPresented: $viewModel.isShowingAlert, presenting: viewModel.alertMessage) { _ in
                Button("OK") {
                    // The ViewModel now controls the alert state.
                    viewModel.isShowingAlert = false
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
    
    /// Initiates the save operation in the ViewModel.
    private func saveStuntGroup() {
        Task {
            await viewModel.createStuntGroup()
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
    
    return AddStuntGroupView(team: team, stuntGroupViewModel: stuntGroupVM) // Pass team and VM
        .environment(\.managedObjectContext, context)
        .environmentObject(stuntGroupVM)
}
