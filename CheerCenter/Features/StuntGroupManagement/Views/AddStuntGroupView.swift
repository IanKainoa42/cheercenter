import SwiftUI

/// A view for creating a new stunt group for a given team.
struct AddStuntGroupView: View {
    @StateObject private var viewModel: AddStuntGroupViewModel
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var stuntGroupViewModel: StuntGroupViewModel

    init(team: Team, stuntGroupViewModel: StuntGroupViewModel) {
        _viewModel = StateObject(
            wrappedValue: AddStuntGroupViewModel(
                team: team,
                stuntGroupViewModel: stuntGroupViewModel
            ))
    }

    var body: some View {
        ModalFormContainer(
            title: "New Stunt Group",
            primaryButtonTitle: "Create Group",
            primaryButtonDisabled: !viewModel.isFormValid,
            leadingButtonTitle: "Cancel",
            leadingAction: { dismiss() },
            errorMessage: viewModel.viewState.error?.localizedDescription,
            isProcessing: viewModel.viewState.isLoading,
            primaryAction: saveStuntGroup
        ) {
            StuntGroupFormContent(
                athletes: viewModel.availableAthletes,
                stuntGroupState: viewModel.stuntGroupState,
                isEditing: false
            )
        }
        .onChange(of: viewModel.shouldDismiss) { _, shouldDismiss in
            if shouldDismiss {
                dismiss()
            }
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

    return AddStuntGroupView(team: team, stuntGroupViewModel: stuntGroupVM)  // Pass team and VM
        .environment(\.managedObjectContext, context)
        .environmentObject(stuntGroupVM)
}
