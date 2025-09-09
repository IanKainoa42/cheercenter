import SwiftUI

struct EditTeamView: View {
    @EnvironmentObject var teamViewModel: TeamViewModel
    @Environment(\.dismiss) private var dismiss
    @FocusState private var isTextFieldFocused: Bool
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Team Name")
                        .font(.headline)
                    
                    TextField("Enter team name", text: $teamViewModel.newTeamName)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                        .submitLabel(.done)
                        .focused($isTextFieldFocused)
                        .onSubmit {
                            if !teamViewModel.newTeamName.isEmpty {
                                teamViewModel.updateTeam()
                                dismiss()
                            }
                        }
                }
                .padding(.horizontal)
                
                VStack(alignment: .leading, spacing: 8) {
                    Text("Team Level")
                        .font(.headline)
                    
                    Picker("Level", selection: $teamViewModel.selectedLevel) {
                        ForEach(teamViewModel.availableLevels, id: \.self) { level in
                            Text("Level \(level)")
                                .tag(level)
                        }
                    }
                    .pickerStyle(SegmentedPickerStyle())
                }
                .padding(.horizontal)
                
                Spacer()
            }
            .navigationTitle("Edit Team")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(content: {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        teamViewModel.updateTeam()
                        dismiss()
                    }
                    .disabled(teamViewModel.newTeamName.isEmpty)
                }
            })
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
    EditTeamView()
        .environmentObject(TeamViewModel())
}
