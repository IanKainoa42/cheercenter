import SwiftUI

struct AddTeamView: View {
    @EnvironmentObject var teamViewModel: TeamViewModel
    @Environment(\.dismiss) private var dismiss
    @FocusState private var isTextFieldFocused: Bool
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                TextField("Team Name", text: $teamViewModel.newTeamName)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .padding()
                    .submitLabel(.done)
                    .focused($isTextFieldFocused)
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
        .onAppear {
            isTextFieldFocused = true
        }
        .onTapGesture {
            isTextFieldFocused = false
        }
        .ignoresSafeArea(.keyboard, edges: .bottom)
    }
}

#Preview {
    AddTeamView()
        .environmentObject(TeamViewModel())
}
