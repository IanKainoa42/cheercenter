import SwiftUI
import CoreData

struct AddStuntGroupView: View {
    let team: NSManagedObject
    @EnvironmentObject var stuntGroupViewModel: StuntGroupViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var groupName = "Select a Flyer"
    @State private var selectedFlyer: NSManagedObject?
    @State private var selectedSpotter: NSManagedObject?
    @State private var selectedMainBase: NSManagedObject?
    @State private var selectedSideBase: NSManagedObject?
    @State private var selectedFrontSpot: NSManagedObject?
    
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
    let team = NSManagedObject(context: context)
    team.setValue(UUID(), forKey: "id")
    team.setValue("Sample Team", forKey: "name")
    team.setValue(Date(), forKey: "createdDate")
    
    return AddStuntGroupView(team: team)
        .environmentObject(StuntGroupViewModel())
}
