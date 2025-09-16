import SwiftUI
import CoreData

struct AddAthleteView: View {
    let team: Team
    @EnvironmentObject var athleteViewModel: AthleteViewModel
    @FocusState private var isTextFieldFocused: Bool

    var body: some View {
        ModalFormContainer(
            title: "New Athlete",
            primaryButtonTitle: "Save",
            primaryButtonDisabled: !athleteViewModel.canSubmitAthlete,
            leadingAction: {
                athleteViewModel.resetForm()
            },
            errorMessage: athleteViewModel.errorMessage,
            isProcessing: athleteViewModel.isLoading,
            primaryAction: {
                guard !athleteViewModel.isLoading else { return }
                athleteViewModel.addAthlete()
            }
        ) {
            Section("Athlete Details") {
                TextField("Athlete Name", text: $athleteViewModel.newAthleteName)
                    .textInputAutocapitalization(.words)
                    .autocorrectionDisabled()
                    .submitLabel(.done)
                    .focused($isTextFieldFocused)
                    .onSubmit {
                        if athleteViewModel.canSubmitAthlete {
                            athleteViewModel.addAthlete()
                        }
                    }
            }
        }
        .onAppear {
            athleteViewModel.setTeam(team)
            if athleteViewModel.newAthleteName.isEmpty {
                athleteViewModel.prepareForAddAthlete()
            }
            isTextFieldFocused = true
        }
        .onDisappear {
            isTextFieldFocused = false
        }
    }
}

#Preview {
    let context = PersistenceController.shared.container.viewContext
    let team = Team(context: context)
    team.id = UUID()
    team.name = "Sample Team"
    team.createdDate = Date()
    return AddAthleteView(team: team)
        .environmentObject(AthleteViewModel())
}
