import CoreData
import Foundation
import SwiftUI

@MainActor
class StuntGroupViewModel: ObservableObject {
    @Published var showingAddStuntGroup = false
    @Published var newStuntGroupName = ""
    @Published var selectedFlyer: Athlete?
    @Published var selectedSpotter: Athlete?
    @Published var selectedMainBase: Athlete?
    @Published var selectedSideBase: Athlete?
    @Published var selectedFrontSpot: Athlete?
    @Published var errorMessage: String?
    @Published var isLoading = false
    
    private let context = PersistenceController.shared.container.viewContext
    private var team: Team?
    
    func setTeam(_ team: Team) {
        self.team = team
    }
    
    func addStuntGroup() {
        guard !newStuntGroupName.isEmpty, let team = team else {
            errorMessage = "Stunt group name cannot be empty or no team selected"
            return
        }
        
        isLoading = true
        errorMessage = nil
        
        context.perform { [weak self] in
            guard let self = self else { return }
            
            let stuntGroup = StuntGroup(context: self.context)
            stuntGroup.id = UUID()
            stuntGroup.name = self.newStuntGroupName
            stuntGroup.createdDate = Date()
            stuntGroup.team = team
            
            // Set athlete positions if selected
            stuntGroup.flyer = self.selectedFlyer
            stuntGroup.spotter = self.selectedSpotter
            stuntGroup.mainBase = self.selectedMainBase
            stuntGroup.sideBase = self.selectedSideBase
            stuntGroup.frontSpot = self.selectedFrontSpot
            
            do {
                try self.context.save()
                DispatchQueue.main.async {
                    self.isLoading = false
                    self.resetForm()
                }
            } catch {
                DispatchQueue.main.async {
                    self.errorMessage = "Failed to save stunt group: \(error.localizedDescription)"
                    self.isLoading = false
                }
            }
        }
    }
    
    func deleteStuntGroup(_ stuntGroup: StuntGroup) {
        isLoading = true
        errorMessage = nil
        
        context.perform { [weak self] in
            guard let self = self else { return }
            
            self.context.delete(stuntGroup)
            
            do {
                try self.context.save()
                DispatchQueue.main.async {
                    self.isLoading = false
                }
            } catch {
                DispatchQueue.main.async {
                    self.errorMessage = "Failed to delete stunt group: \(error.localizedDescription)"
                    self.isLoading = false
                }
            }
        }
    }
    
    func updateStuntGroup(_ stuntGroup: StuntGroup, name: String, flyer: Athlete?, spotter: Athlete?, mainBase: Athlete?, sideBase: Athlete?, frontSpot: Athlete?) {
        isLoading = true
        errorMessage = nil
        
        context.perform { [weak self] in
            guard let self = self else { return }
            
            let stuntGroupInContext = self.context.object(with: stuntGroup.objectID) as! StuntGroup
            stuntGroupInContext.name = name
            stuntGroupInContext.flyer = flyer
            stuntGroupInContext.spotter = spotter
            stuntGroupInContext.mainBase = mainBase
            stuntGroupInContext.sideBase = sideBase
            stuntGroupInContext.frontSpot = frontSpot
            
            do {
                try self.context.save()
                DispatchQueue.main.async {
                    self.isLoading = false
                }
            } catch {
                DispatchQueue.main.async {
                    self.errorMessage = "Failed to update stunt group: \(error.localizedDescription)"
                    self.isLoading = false
                }
            }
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
        let request = NSFetchRequest<StuntGroup>(entityName: "StuntGroup")
        request.predicate = NSPredicate(format: "team == %@", team)
        request.sortDescriptors = [NSSortDescriptor(key: "name", ascending: true)]
        
        do {
            return try context.fetch(request)
        } catch {
            errorMessage = "Failed to fetch stunt groups: \(error.localizedDescription)"
            return []
        }
    }
    
    func getAthletes(for team: Team) -> [Athlete] {
        let request = NSFetchRequest<Athlete>(entityName: "Athlete")
        request.predicate = NSPredicate(format: "team == %@", team)
        request.sortDescriptors = [NSSortDescriptor(key: "name", ascending: true)]
        
        do {
            return try context.fetch(request)
        } catch {
            errorMessage = "Failed to fetch athletes: \(error.localizedDescription)"
            return []
        }
    }
    
    // MARK: - Helper Methods
    
    func getStuntGroupName(_ stuntGroup: StuntGroup) -> String {
        return stuntGroup.name ?? "Unknown Stunt Group"
    }
    
    func getStuntGroupTeam(_ stuntGroup: StuntGroup) -> Team? {
        return stuntGroup.team
    }
    
    func getStuntGroupFlyer(_ stuntGroup: StuntGroup) -> Athlete? {
        return stuntGroup.flyer
    }
    
    func getStuntGroupSpotter(_ stuntGroup: StuntGroup) -> Athlete? {
        return stuntGroup.spotter
    }
    
    func getStuntGroupMainBase(_ stuntGroup: StuntGroup) -> Athlete? {
        return stuntGroup.mainBase
    }
    
    func getStuntGroupSideBase(_ stuntGroup: StuntGroup) -> Athlete? {
        return stuntGroup.sideBase
    }
    
    func getStuntGroupFrontSpot(_ stuntGroup: StuntGroup) -> Athlete? {
        return stuntGroup.frontSpot
    }
    
    // MARK: - Error Handling
    
    func clearError() {
        errorMessage = nil
    }
}
