import SwiftUI

struct AddAthleteView: View {
    @EnvironmentObject var athleteViewModel: AthleteViewModel
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                TextField("Athlete Name", text: $athleteViewModel.newAthleteName)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .padding()
                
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
    AddAthleteView()
        .environmentObject(AthleteViewModel())
}
