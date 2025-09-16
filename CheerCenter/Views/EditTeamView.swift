import SwiftUI

struct EditTeamView: View {
    @EnvironmentObject var teamViewModel: TeamViewModel
    @FocusState private var isTextFieldFocused: Bool

    var body: some View {
        ModalFormContainer(
            title: "Edit Team",
            primaryButtonTitle: "Save",
            primaryButtonDisabled: !teamViewModel.canSubmitTeam,
            leadingAction: {
                teamViewModel.resetForm()
            },
            errorMessage: teamViewModel.errorMessage,
            isProcessing: teamViewModel.isLoading,
            primaryAction: {
                guard !teamViewModel.isLoading else { return }
                teamViewModel.updateTeam()
            }
        ) {
            TeamFormFields(
                name: $teamViewModel.newTeamName,
                selectedLevel: $teamViewModel.selectedLevel,
                availableLevels: teamViewModel.availableLevels,
                focusBinding: $isTextFieldFocused,
                onSubmit: {
                    if teamViewModel.canSubmitTeam {
                        teamViewModel.updateTeam()
                    }
                }
            )
        }
        .onAppear {
            isTextFieldFocused = true
        }
        .onDisappear {
            isTextFieldFocused = false
        }
    }
}

#Preview {
    EditTeamView()
        .environmentObject(TeamViewModel())
}
