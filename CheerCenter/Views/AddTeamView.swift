import SwiftUI

struct AddTeamView: View {
    @EnvironmentObject var teamViewModel: TeamViewModel
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                TextField("Team Name", text: $teamViewModel.newTeamName)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .padding()
                    .submitLabel(.done)
                    .onSubmit {
                        if !teamViewModel.newTeamName.isEmpty {
                            teamViewModel.addTeam()
                            dismiss()
                        }
                    }
                
                Spacer()
            }
            .navigationTitle("New Team")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        teamViewModel.addTeam()
                        dismiss()
                    }
                    .disabled(teamViewModel.newTeamName.isEmpty)
                }
            }
        }
    }
}

#Preview {
    AddTeamView()
        .environmentObject(TeamViewModel())
}
