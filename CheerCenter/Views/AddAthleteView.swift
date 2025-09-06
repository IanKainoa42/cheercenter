import SwiftUI

struct AddAthleteView: View {
    let team: Team
    @EnvironmentObject var athleteViewModel: AthleteViewModel
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                TextField("Athlete Name", text: $athleteViewModel.newAthleteName)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .padding()
                    .submitLabel(.done)
                    .onSubmit {
                        if !athleteViewModel.newAthleteName.isEmpty {
                            athleteViewModel.addAthlete()
                            dismiss()
                        }
                    }
                
                Spacer()
            }
            .navigationTitle("New Athlete")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        athleteViewModel.addAthlete()
                        dismiss()
                    }
                    .disabled(athleteViewModel.newAthleteName.isEmpty)
                }
            }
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
