import SwiftUI
import CoreData
import UIKit

struct EditStuntGroupView: View {
    let stuntGroup: StuntGroup
    let team: Team
    @EnvironmentObject var stuntGroupViewModel: StuntGroupViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var groupName: String
    @State private var selectedFlyer: Athlete?
    @State private var selectedSpotter: Athlete?
    @State private var selectedMainBase: Athlete?
    @State private var selectedSideBase: Athlete?
    @State private var selectedFrontSpot: Athlete?
    
    init(stuntGroup: StuntGroup, team: Team) {
        self.stuntGroup = stuntGroup
        self.team = team
        self._groupName = State(initialValue: stuntGroup.name ?? "")
        self._selectedFlyer = State(initialValue: stuntGroup.flyer)
        self._selectedSpotter = State(initialValue: stuntGroup.spotter)
        self._selectedMainBase = State(initialValue: stuntGroup.mainBase)
        self._selectedSideBase = State(initialValue: stuntGroup.sideBase)
        self._selectedFrontSpot = State(initialValue: stuntGroup.frontSpot)
    }
    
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
            .navigationTitle("Edit Stunt Group")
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
        stuntGroupViewModel.updateStuntGroup(
            stuntGroup,
            name: groupName,
            flyer: selectedFlyer,
            spotter: selectedSpotter,
            mainBase: selectedMainBase,
            sideBase: selectedSideBase,
            frontSpot: selectedFrontSpot
        )
        dismiss()
    }
}

#Preview {
    let context = PersistenceController.shared.container.viewContext
    let team = Team(context: context)
    team.id = UUID()
    team.name = "Sample Team"
    team.createdDate = Date()
    
    let stuntGroup = StuntGroup(context: context)
    stuntGroup.id = UUID()
    stuntGroup.name = "Group 1"
    stuntGroup.createdDate = Date()
    stuntGroup.team = team
    
    return EditStuntGroupView(stuntGroup: stuntGroup, team: team)
        .environmentObject(StuntGroupViewModel())
}
