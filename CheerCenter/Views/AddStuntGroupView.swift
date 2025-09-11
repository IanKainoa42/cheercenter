import SwiftUI
import CoreData
import UIKit

struct AddStuntGroupView: View {
    let team: Team
    @EnvironmentObject var stuntGroupViewModel: StuntGroupViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var groupName = "Select a Flyer"
    @State private var selectedFlyer: Athlete?
    @State private var selectedSpotter: Athlete?
    @State private var selectedMainBase: Athlete?
    @State private var selectedSideBase: Athlete?
    @State private var selectedFrontSpot: Athlete?
    
    private var athletes: [Athlete] {
        stuntGroupViewModel.getAthletes(for: team)
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Group Name: \(groupName)")
                        .font(.headline)
                        .foregroundColor(.blue)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding()
                .background(Color(UIColor.systemGray6))
                .cornerRadius(10)
                
                VStack(alignment: .leading, spacing: 16) {
                    Picker("Flyer", selection: $selectedFlyer) {
                        Text("None").tag(nil as Athlete?)
                        ForEach(athletes, id: \.objectID) { athlete in
                            Text(athlete.name ?? "Unknown").tag(athlete as Athlete?)
                        }
                    }
                    .onChange(of: selectedFlyer) { _, newFlyer in
                        if let flyer = newFlyer {
                            groupName = flyer.name ?? "Unknown Flyer"
                        } else {
                            groupName = "Select a Flyer"
                        }
                    }
                    
                    Picker("Spotter", selection: $selectedSpotter) {
                        Text("None").tag(nil as Athlete?)
                        ForEach(athletes, id: \.objectID) { athlete in
                            Text(athlete.name ?? "Unknown").tag(athlete as Athlete?)
                        }
                    }
                    
                    Picker("Main Base", selection: $selectedMainBase) {
                        Text("None").tag(nil as Athlete?)
                        ForEach(athletes, id: \.objectID) { athlete in
                            Text(athlete.name ?? "Unknown").tag(athlete as Athlete?)
                        }
                    }
                    
                    Picker("Side Base", selection: $selectedSideBase) {
                        Text("None").tag(nil as Athlete?)
                        ForEach(athletes, id: \.objectID) { athlete in
                            Text(athlete.name ?? "Unknown").tag(athlete as Athlete?)
                        }
                    }
                    
                    Picker("Front Spot", selection: $selectedFrontSpot) {
                        Text("None").tag(nil as Athlete?)
                        ForEach(athletes, id: \.objectID) { athlete in
                            Text(athlete.name ?? "Unknown").tag(athlete as Athlete?)
                        }
                    }
                }
                .padding()
                
                Spacer()
            }
            .padding()
            .navigationTitle("Add Stunt Group")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        saveStuntGroup()
                    }
                    .disabled(selectedFlyer == nil)
                }
            }
        }
    }
    
    private func saveStuntGroup() {
        stuntGroupViewModel.setTeam(team)
        stuntGroupViewModel.selectedFlyer = selectedFlyer
        stuntGroupViewModel.selectedSpotter = selectedSpotter
        stuntGroupViewModel.selectedMainBase = selectedMainBase
        stuntGroupViewModel.selectedSideBase = selectedSideBase
        stuntGroupViewModel.selectedFrontSpot = selectedFrontSpot
        stuntGroupViewModel.newStuntGroupName = groupName
        stuntGroupViewModel.addStuntGroup()
        dismiss()
    }
}

#Preview {
    let context = PersistenceController.shared.container.viewContext
    let team = Team(context: context)
    team.id = UUID()
    team.name = "Sample Team"
    team.createdDate = Date()
    
    return AddStuntGroupView(team: team)
        .environmentObject(StuntGroupViewModel())
}
