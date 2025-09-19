import SwiftUI
import CoreData

struct AddStuntGroupView: View {
    let team: Team
    @EnvironmentObject var stuntGroupViewModel: StuntGroupViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var groupName = "Select a Flyer"
    @State private var selectedFlyerId: String?
    @State private var selectedSpotterId: String?
    @State private var selectedMainBaseId: String?
    @State private var selectedSideBaseId: String?
    @State private var selectedFrontSpotId: String?
    
    private var athletes: [Athlete] {
        stuntGroupViewModel.getAthletes(for: team)
    }
    
    private func athlete(for id: String?) -> Athlete? {
        guard let idString = id else { return nil }
        return athletes.first { $0.objectID.uriRepresentation().absoluteString == idString }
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
                .background(Color.gray.opacity(0.1))
                .cornerRadius(10)
                
                VStack(alignment: .leading, spacing: 16) {
                    Picker("Flyer", selection: $selectedFlyerId) {
                        Text("None").tag(nil as String?)
                        ForEach(athletes, id: \.objectID) { athlete in
                            Text(athlete.name ?? "Unknown").tag(athlete.objectID.uriRepresentation().absoluteString as String?)
                        }
                    }
                    .onChange(of: selectedFlyerId) { _, newId in
                        if let flyer = athlete(for: newId) {
                            groupName = flyer.name ?? "Unknown Flyer"
                        } else {
                            groupName = "Select a Flyer"
                        }
                    }
                    
                    Picker("Spotter", selection: $selectedSpotterId) {
                        Text("None").tag(nil as String?)
                        ForEach(athletes, id: \.objectID) { athlete in
                            Text(athlete.name ?? "Unknown").tag(athlete.objectID.uriRepresentation().absoluteString as String?)
                        }
                    }
                    
                    Picker("Main Base", selection: $selectedMainBaseId) {
                        Text("None").tag(nil as String?)
                        ForEach(athletes, id: \.objectID) { athlete in
                            Text(athlete.name ?? "Unknown").tag(athlete.objectID.uriRepresentation().absoluteString as String?)
                        }
                    }
                    
                    Picker("Side Base", selection: $selectedSideBaseId) {
                        Text("None").tag(nil as String?)
                        ForEach(athletes, id: \.objectID) { athlete in
                            Text(athlete.name ?? "Unknown").tag(athlete.objectID.uriRepresentation().absoluteString as String?)
                        }
                    }
                    
                    Picker("Front Spot", selection: $selectedFrontSpotId) {
                        Text("None").tag(nil as String?)
                        ForEach(athletes, id: \.objectID) { athlete in
                            Text(athlete.name ?? "Unknown").tag(athlete.objectID.uriRepresentation().absoluteString as String?)
                        }
                    }
                }
                .padding()
                
                Spacer()
            }
            .padding()
            .navigationTitle("Add Stunt Group")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                #if os(iOS)
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") { saveStuntGroup() }
                        .disabled(selectedFlyerId == nil)
                }
                #else
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { saveStuntGroup() }
                        .disabled(selectedFlyerId == nil)
                }
                #endif
            }
        }
    }
    
    private func saveStuntGroup() {
        stuntGroupViewModel.setTeam(team)
        stuntGroupViewModel.selectedFlyer = athlete(for: selectedFlyerId)
        stuntGroupViewModel.selectedSpotter = athlete(for: selectedSpotterId)
        stuntGroupViewModel.selectedMainBase = athlete(for: selectedMainBaseId)
        stuntGroupViewModel.selectedSideBase = athlete(for: selectedSideBaseId)
        stuntGroupViewModel.selectedFrontSpot = athlete(for: selectedFrontSpotId)
        stuntGroupViewModel.newStuntGroupName = groupName
        Task {
            await stuntGroupViewModel.addStuntGroup()
        }
        dismiss()
    }
}

private func makeSampleTeam() -> NSManagedObject {
    let context = PersistenceController.shared.container.viewContext
    let entity = NSEntityDescription.entity(forEntityName: "Team", in: context)!
    let t = NSManagedObject(entity: entity, insertInto: context)
    t.setValue(UUID(), forKey: "id")
    t.setValue("Sample Team", forKey: "name")
    t.setValue(Date(), forKey: "createdDate")
    return t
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
