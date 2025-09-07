import SwiftUI
import CoreData

struct StuntGroupManagementView: View {
    let team: NSManagedObject
    @EnvironmentObject var stuntGroupViewModel: StuntGroupViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var showingAddStuntGroup = false
    
    var body: some View {
        NavigationView {
            VStack {
                if stuntGroupViewModel.getStuntGroups(for: team).isEmpty {
                    VStack(spacing: 20) {
                        Image(systemName: "person.3.fill")
                            .font(.system(size: 60))
                            .foregroundColor(.gray)
                        
                        Text("No Stunt Groups")
                            .font(.title2)
                            .fontWeight(.semibold)
                        
                        Text("Create stunt groups to organize your athletes for stunting")
                            .font(.body)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                        
                        Button("Add Stunt Group") {
                            showingAddStuntGroup = true
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    .padding()
                } else {
                    List {
                        ForEach(stuntGroupViewModel.getStuntGroups(for: team), id: \.objectID) { stuntGroup in
                            StuntGroupRowView(stuntGroup: stuntGroup, team: team)
                        }
                        .onDelete(perform: deleteStuntGroups)
                    }
                }
            }
            .navigationTitle("Stunt Groups")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Done") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Add") {
                        showingAddStuntGroup = true
                    }
                }
            }
            .sheet(isPresented: $showingAddStuntGroup) {
                AddStuntGroupView(team: team)
                    .environmentObject(stuntGroupViewModel)
            }
        }
    }
    
    private func deleteStuntGroups(offsets: IndexSet) {
        let stuntGroups = stuntGroupViewModel.getStuntGroups(for: team)
        for index in offsets {
            stuntGroupViewModel.deleteStuntGroup(stuntGroups[index])
        }
    }
}

struct StuntGroupRowView: View {
    let stuntGroup: NSManagedObject
    let team: NSManagedObject
    @State private var showingEditSheet = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(stuntGroup.value(forKey: "name") as? String ?? "Unnamed Group")
                        .font(.headline)
                    if let flyer = stuntGroup.value(forKey: "flyer") as? NSManagedObject {
                        Text("Flyer: \(flyer.value(forKey: "name") as? String ?? "Unknown")")
                            .font(.caption)
                            .foregroundColor(.blue)
                    }
                }
                Spacer()
                Button("Edit") {
                    showingEditSheet = true
                }
                .font(.caption)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                if let spotter = stuntGroup.value(forKey: "spotter") as? NSManagedObject {
                    HStack {
                        Image(systemName: "person.fill")
                            .foregroundColor(.green)
                        Text("Spotter: \(spotter.value(forKey: "name") as? String ?? "Unknown")")
                            .font(.caption)
                    }
                }
                
                if let mainBase = stuntGroup.value(forKey: "mainBase") as? NSManagedObject {
                    HStack {
                        Image(systemName: "person.fill")
                            .foregroundColor(.orange)
                        Text("Main Base: \(mainBase.value(forKey: "name") as? String ?? "Unknown")")
                            .font(.caption)
                    }
                }
                
                if let sideBase = stuntGroup.value(forKey: "sideBase") as? NSManagedObject {
                    HStack {
                        Image(systemName: "person.fill")
                            .foregroundColor(.purple)
                        Text("Side Base: \(sideBase.value(forKey: "name") as? String ?? "Unknown")")
                            .font(.caption)
                    }
                }
                
                if let frontSpot = stuntGroup.value(forKey: "frontSpot") as? NSManagedObject {
                    HStack {
                        Image(systemName: "person.fill")
                            .foregroundColor(.red)
                        Text("Front Spot: \(frontSpot.value(forKey: "name") as? String ?? "Unknown")")
                            .font(.caption)
                    }
                }
            }
        }
        .padding(.vertical, 4)
        .sheet(isPresented: $showingEditSheet) {
            EditStuntGroupView(stuntGroup: stuntGroup, team: team)
        }
    }
}

#Preview {
    let context = PersistenceController.shared.container.viewContext
    let team = NSManagedObject(context: context)
    team.setValue(UUID(), forKey: "id")
    team.setValue("Sample Team", forKey: "name")
    team.setValue(Date(), forKey: "createdDate")
    
    return StuntGroupManagementView(team: team)
        .environmentObject(StuntGroupViewModel())
}
