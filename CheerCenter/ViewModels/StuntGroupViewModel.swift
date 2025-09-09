import CoreData
import Foundation

class StuntGroupViewModel: ObservableObject {
    @Published var showingAddStuntGroup = false
    @Published var newStuntGroupName = ""
    @Published var selectedFlyer: Athlete?
    @Published var selectedSpotter: Athlete?
    @Published var selectedMainBase: Athlete?
    @Published var selectedSideBase: Athlete?
    @Published var selectedFrontSpot: Athlete?
    
    private let context = PersistenceController.shared.container.viewContext
    private var team: Team?
    
    func setTeam(_ team: Team) {
        self.team = team
    }
    
    func addStuntGroup() {
        guard !newStuntGroupName.isEmpty, let team = team else { return }
        
        let stuntGroup = StuntGroup(context: context)
        stuntGroup.id = UUID()
        stuntGroup.name = newStuntGroupName
        stuntGroup.createdDate = Date()
        stuntGroup.team = team
        
        // Set athlete positions if selected
        stuntGroup.flyer = selectedFlyer
        stuntGroup.spotter = selectedSpotter
        stuntGroup.mainBase = selectedMainBase
        stuntGroup.sideBase = selectedSideBase
        stuntGroup.frontSpot = selectedFrontSpot
        
        do {
            try context.save()
            resetForm()
        } catch {
            print("Failed to save stunt group: \(error)")
        }
    }
    
    func deleteStuntGroup(_ stuntGroup: StuntGroup) {
        context.delete(stuntGroup)
        do {
            try context.save()
        } catch {
            print("Failed to delete stunt group: \(error)")
        }
    }
    
    func updateStuntGroup(_ stuntGroup: StuntGroup, name: String, flyer: Athlete?, spotter: Athlete?, mainBase: Athlete?, sideBase: Athlete?, frontSpot: Athlete?) {
        stuntGroup.name = name
        stuntGroup.flyer = flyer
        stuntGroup.spotter = spotter
        stuntGroup.mainBase = mainBase
        stuntGroup.sideBase = sideBase
        stuntGroup.frontSpot = frontSpot
        
        do {
            try context.save()
        } catch {
            print("Failed to update stunt group: \(error)")
        }
    }
    
    private func resetForm() {
        newStuntGroupName = ""
        selectedFlyer = nil
        selectedSpotter = nil
        selectedMainBase = nil
        selectedSideBase = nil
        selectedFrontSpot = nil
        showingAddStuntGroup = false
    }
    
    func getStuntGroups(for team: Team) -> [StuntGroup] {
        let request: NSFetchRequest<StuntGroup> = StuntGroup.fetchRequest()
        request.predicate = NSPredicate(format: "team == %@", team)
        request.sortDescriptors = [NSSortDescriptor(key: "name", ascending: true)]
        
        do {
            return try context.fetch(request)
        } catch {
            print("Failed to fetch stunt groups: \(error)")
            return []
        }
    }
    
    func getAthletes(for team: Team) -> [Athlete] {
        let request: NSFetchRequest<Athlete> = Athlete.fetchRequest()
        request.predicate = NSPredicate(format: "team == %@", team)
        request.sortDescriptors = [NSSortDescriptor(key: "name", ascending: true)]
        
        do {
            return try context.fetch(request)
        } catch {
            print("Failed to fetch athletes: \(error)")
            return []
        }
    }
}
