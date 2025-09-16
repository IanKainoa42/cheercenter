import SwiftUI

struct AddTeamView: View {
    @EnvironmentObject var teamViewModel: TeamViewModel
    @FocusState private var isTextFieldFocused: Bool

    var body: some View {
        ModalFormContainer(
            title: "New Team",
            primaryButtonTitle: "Save",
            primaryButtonDisabled: !teamViewModel.canSubmitTeam,
            leadingAction: {
                teamViewModel.resetForm()
            },
            errorMessage: teamViewModel.errorMessage,
            isProcessing: teamViewModel.isLoading,
            primaryAction: {
                guard !teamViewModel.isLoading else { return }
                teamViewModel.addTeam()
            }
        ) {
            TeamFormFields(
                name: $teamViewModel.newTeamName,
                selectedLevel: $teamViewModel.selectedLevel,
                availableLevels: teamViewModel.availableLevels,
                focusBinding: $isTextFieldFocused,
                onSubmit: {
                    if teamViewModel.canSubmitTeam {
                        teamViewModel.addTeam()
                    }
                }
            )
        }
        .onAppear {
            if teamViewModel.newTeamName.isEmpty {
                teamViewModel.prepareForAddTeam()
            }
            isTextFieldFocused = true
        }
        .onDisappear {
            isTextFieldFocused = false
        }
    }
}

#Preview {
    AddTeamView()
        .environmentObject(TeamViewModel())
}
