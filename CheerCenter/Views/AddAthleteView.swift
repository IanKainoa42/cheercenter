import SwiftUI
import CoreData

struct AddAthleteView: View {
    let team: NSManagedObject
    @EnvironmentObject var athleteViewModel: AthleteViewModel
    @Environment(\.dismiss) private var dismiss
    @FocusState private var isTextFieldFocused: Bool
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                TextField("Athlete Name", text: $athleteViewModel.newAthleteName)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .padding()
                    .submitLabel(.done)
                    .focused($isTextFieldFocused)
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
    let context = PersistenceController.shared.container.viewContext
    let team = NSManagedObject(context: context)
    team.setValue(UUID(), forKey: "id")
    team.setValue("Sample Team", forKey: "name")
    team.setValue(Date(), forKey: "createdDate")
    return AddAthleteView(team: team)
        .environmentObject(AthleteViewModel())
}
