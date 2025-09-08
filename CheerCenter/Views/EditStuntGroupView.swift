import SwiftUI
import CoreData

struct EditStuntGroupView: View {
    let stuntGroup: NSManagedObject
    let team: NSManagedObject
    @EnvironmentObject var stuntGroupViewModel: StuntGroupViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var groupName: String
    @State private var selectedFlyer: NSManagedObject?
    @State private var selectedSpotter: NSManagedObject?
    @State private var selectedMainBase: NSManagedObject?
    @State private var selectedSideBase: NSManagedObject?
    @State private var selectedFrontSpot: NSManagedObject?
    
    init(stuntGroup: NSManagedObject, team: NSManagedObject) {
        self.stuntGroup = stuntGroup
        self.team = team
        self._groupName = State(initialValue: stuntGroup.value(forKey: "name") as? String ?? "")
        self._selectedFlyer = State(initialValue: stuntGroup.value(forKey: "flyer") as? NSManagedObject)
        self._selectedSpotter = State(initialValue: stuntGroup.value(forKey: "spotter") as? NSManagedObject)
        self._selectedMainBase = State(initialValue: stuntGroup.value(forKey: "mainBase") as? NSManagedObject)
        self._selectedSideBase = State(initialValue: stuntGroup.value(forKey: "sideBase") as? NSManagedObject)
        self._selectedFrontSpot = State(initialValue: stuntGroup.value(forKey: "frontSpot") as? NSManagedObject)
    }
    
    private var athletes: [NSManagedObject] {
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
                        Text("None").tag(nil as NSManagedObject?)
                        ForEach(athletes, id: \.objectID) { athlete in
                            Text(athlete.value(forKey: "name") as? String ?? "Unknown").tag(athlete as NSManagedObject?)
                        }
                    }
                    .onChange(of: selectedFlyer) { _, newFlyer in
                        if let flyer = newFlyer {
                            groupName = flyer.value(forKey: "name") as? String ?? "Unknown Flyer"
                        } else {
                            groupName = "Select a Flyer"
                        }
                    }
                    
                    Picker("Spotter", selection: $selectedSpotter) {
                        Text("None").tag(nil as NSManagedObject?)
                        ForEach(athletes, id: \.objectID) { athlete in
                            Text(athlete.value(forKey: "name") as? String ?? "Unknown").tag(athlete as NSManagedObject?)
                        }
                    }
                    
                    Picker("Main Base", selection: $selectedMainBase) {
                        Text("None").tag(nil as NSManagedObject?)
                        ForEach(athletes, id: \.objectID) { athlete in
                            Text(athlete.value(forKey: "name") as? String ?? "Unknown").tag(athlete as NSManagedObject?)
                        }
                    }
                    
                    Picker("Side Base", selection: $selectedSideBase) {
                        Text("None").tag(nil as NSManagedObject?)
                        ForEach(athletes, id: \.objectID) { athlete in
                            Text(athlete.value(forKey: "name") as? String ?? "Unknown").tag(athlete as NSManagedObject?)
                        }
                    }
                    
                    Picker("Front Spot", selection: $selectedFrontSpot) {
                        Text("None").tag(nil as NSManagedObject?)
                        ForEach(athletes, id: \.objectID) { athlete in
                            Text(athlete.value(forKey: "name") as? String ?? "Unknown").tag(athlete as NSManagedObject?)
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
    let team = NSManagedObject(context: context)
    team.setValue(UUID(), forKey: "id")
    team.setValue("Sample Team", forKey: "name")
    team.setValue(Date(), forKey: "createdDate")
    
    let stuntGroup = NSManagedObject(context: context)
    stuntGroup.setValue(UUID(), forKey: "id")
    stuntGroup.setValue("Group 1", forKey: "name")
    stuntGroup.setValue(Date(), forKey: "createdDate")
    stuntGroup.setValue(team, forKey: "team")
    
    return EditStuntGroupView(stuntGroup: stuntGroup, team: team)
        .environmentObject(StuntGroupViewModel())
}
