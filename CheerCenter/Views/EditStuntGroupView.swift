import SwiftUI
import CoreData

struct EditStuntGroupView: View {
    let stuntGroup: StuntGroup
    let team: Team
    @EnvironmentObject var stuntGroupViewModel: StuntGroupViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var groupName: String
    @State private var selectedFlyerId: NSManagedObjectID?
    @State private var selectedSpotterId: NSManagedObjectID?
    @State private var selectedMainBaseId: NSManagedObjectID?
    @State private var selectedSideBaseId: NSManagedObjectID?
    @State private var selectedFrontSpotId: NSManagedObjectID?
    
    init(stuntGroup: StuntGroup, team: Team) {
        self.stuntGroup = stuntGroup
        self.team = team
        self._groupName = State(initialValue: stuntGroup.name ?? "")
        self._selectedFlyerId = State(initialValue: stuntGroup.flyer?.objectID)
        self._selectedSpotterId = State(initialValue: stuntGroup.spotter?.objectID)
        self._selectedMainBaseId = State(initialValue: stuntGroup.mainBase?.objectID)
        self._selectedSideBaseId = State(initialValue: stuntGroup.sideBase?.objectID)
        self._selectedFrontSpotId = State(initialValue: stuntGroup.frontSpot?.objectID)
    }
    
    private var athletes: [Athlete] {
        stuntGroupViewModel.getAthletes(for: team)
    }
    
    private func athlete(for id: NSManagedObjectID?) -> Athlete? {
        guard let id else { return nil }
        return athletes.first { $0.objectID == id }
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
                        Text("None").tag(nil as NSManagedObjectID?)
                        ForEach(athletes, id: \.objectID) { athlete in
                            Text(athlete.name ?? "Unknown").tag(athlete.objectID as NSManagedObjectID?)
                        }
                    }
                    .onChange(of: selectedFlyerId) { _, newId in
                        if let flyer = athlete(for: newId) {
                            groupName = flyer.name ?? "Unknown Flyer"
                        } else {
                            groupName = "Select a Flyer"
                        }
                    }
                    
                    // Show warning if athlete is already assigned to another stunt group
                    if let selectedFlyer = athlete(for: selectedFlyerId),
                       let existingGroups = selectedFlyer.stuntGroupsAsFlyer,
                       existingGroups.count > 1 || (existingGroups.count == 1 && !existingGroups.contains(stuntGroup)) {
                        HStack {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundColor(.orange)
                            Text("\(selectedFlyer.name ?? "This athlete") is already a flyer in \(existingGroups.count - (existingGroups.contains(stuntGroup) ? 1 : 0)) other stunt group\(existingGroups.count - (existingGroups.contains(stuntGroup) ? 1 : 0) == 1 ? "" : "s")")
                                .font(.caption)
                                .foregroundColor(.orange)
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.orange.opacity(0.1))
                        .cornerRadius(6)
                    }
                    
                    Picker("Spotter", selection: $selectedSpotterId) {
                        Text("None").tag(nil as NSManagedObjectID?)
                        ForEach(athletes, id: \.objectID) { athlete in
                            Text(athlete.name ?? "Unknown").tag(athlete.objectID as NSManagedObjectID?)
                        }
                    }
                    
                    // Show warning if spotter is already assigned to another stunt group
                    if let selectedSpotter = athlete(for: selectedSpotterId),
                       let existingGroups = selectedSpotter.stuntGroupsAsSpotter,
                       existingGroups.count > 1 || (existingGroups.count == 1 && !existingGroups.contains(stuntGroup)) {
                        HStack {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundColor(.orange)
                            Text("\(selectedSpotter.name ?? "This athlete") is already a spotter in \(existingGroups.count - (existingGroups.contains(stuntGroup) ? 1 : 0)) other stunt group\(existingGroups.count - (existingGroups.contains(stuntGroup) ? 1 : 0) == 1 ? "" : "s")")
                                .font(.caption)
                                .foregroundColor(.orange)
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.orange.opacity(0.1))
                        .cornerRadius(6)
                    }
                    
                    Picker("Main Base", selection: $selectedMainBaseId) {
                        Text("None").tag(nil as NSManagedObjectID?)
                        ForEach(athletes, id: \.objectID) { athlete in
                            Text(athlete.name ?? "Unknown").tag(athlete.objectID as NSManagedObjectID?)
                        }
                    }
                    
                    // Show warning if main base is already assigned to another stunt group
                    if let selectedMainBase = athlete(for: selectedMainBaseId),
                       let existingGroups = selectedMainBase.stuntGroupsAsMainBase,
                       existingGroups.count > 1 || (existingGroups.count == 1 && !existingGroups.contains(stuntGroup)) {
                        HStack {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundColor(.orange)
                            Text("\(selectedMainBase.name ?? "This athlete") is already a main base in \(existingGroups.count - (existingGroups.contains(stuntGroup) ? 1 : 0)) other stunt group\(existingGroups.count - (existingGroups.contains(stuntGroup) ? 1 : 0) == 1 ? "" : "s")")
                                .font(.caption)
                                .foregroundColor(.orange)
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.orange.opacity(0.1))
                        .cornerRadius(6)
                    }
                    
                    Picker("Side Base", selection: $selectedSideBaseId) {
                        Text("None").tag(nil as NSManagedObjectID?)
                        ForEach(athletes, id: \.objectID) { athlete in
                            Text(athlete.name ?? "Unknown").tag(athlete.objectID as NSManagedObjectID?)
                        }
                    }
                    
                    // Show warning if side base is already assigned to another stunt group
                    if let selectedSideBase = athlete(for: selectedSideBaseId),
                       let existingGroups = selectedSideBase.stuntGroupsAsSideBase,
                       existingGroups.count > 1 || (existingGroups.count == 1 && !existingGroups.contains(stuntGroup)) {
                        HStack {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundColor(.orange)
                            Text("\(selectedSideBase.name ?? "This athlete") is already a side base in \(existingGroups.count - (existingGroups.contains(stuntGroup) ? 1 : 0)) other stunt group\(existingGroups.count - (existingGroups.contains(stuntGroup) ? 1 : 0) == 1 ? "" : "s")")
                                .font(.caption)
                                .foregroundColor(.orange)
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.orange.opacity(0.1))
                        .cornerRadius(6)
                    }
                    
                    Picker("Front Spot", selection: $selectedFrontSpotId) {
                        Text("None").tag(nil as NSManagedObjectID?)
                        ForEach(athletes, id: \.objectID) { athlete in
                            Text(athlete.name ?? "Unknown").tag(athlete.objectID as NSManagedObjectID?)
                        }
                    }
                    
                    // Show warning if front spot is already assigned to another stunt group
                    if let selectedFrontSpot = athlete(for: selectedFrontSpotId),
                       let existingGroups = selectedFrontSpot.stuntGroupsAsFrontSpot,
                       existingGroups.count > 1 || (existingGroups.count == 1 && !existingGroups.contains(stuntGroup)) {
                        HStack {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundColor(.orange)
                            Text("\(selectedFrontSpot.name ?? "This athlete") is already a front spot in \(existingGroups.count - (existingGroups.contains(stuntGroup) ? 1 : 0)) other stunt group\(existingGroups.count - (existingGroups.contains(stuntGroup) ? 1 : 0) == 1 ? "" : "s")")
                                .font(.caption)
                                .foregroundColor(.orange)
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.orange.opacity(0.1))
                        .cornerRadius(6)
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
                    .disabled(selectedFlyerId == nil)
                }
            }
        }
    }
    
    private func saveStuntGroup() {
        Task {
            await stuntGroupViewModel.updateStuntGroup(
                stuntGroup,
                name: groupName,
                flyer: athlete(for: selectedFlyerId),
                spotter: athlete(for: selectedSpotterId),
                mainBase: athlete(for: selectedMainBaseId),
                sideBase: athlete(for: selectedSideBaseId),
                frontSpot: athlete(for: selectedFrontSpotId)
            )
        }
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
