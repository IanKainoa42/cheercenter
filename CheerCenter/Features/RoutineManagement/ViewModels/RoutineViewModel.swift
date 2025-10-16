//
//  RoutineViewModel.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import CoreData
import Foundation
import SwiftUI

@MainActor
final class RoutineViewModel: BaseViewModelImpl {
    @Published var showingAddRoutine = false
    
    private var viewContext: NSManagedObjectContext {
        PersistenceController.shared.container.viewContext
    }
    
    // MARK: SPLIT CANDIDATE: Core Data Helpers (createEntity, Core Data operations)
    
    // MARK: SPLIT CANDIDATE: Section/Category Logic
    
    // MARK: SPLIT CANDIDATE: State/Form Helpers
    
    // MARK: - Category Management
    
    /// Get all categories for a routine
    func getCategoriesForRoutine(_ routine: NSManagedObject) -> [NSManagedObject] {
        let categories = routine.mutableSetValue(forKey: "categories")
        return categories.allObjects as? [NSManagedObject] ?? []
    }
    
    /// Add a category to a routine
    func addCategoryToRoutine(_ category: NSManagedObject, routine: NSManagedObject) {
        // CategoryService.shared.addCategoryToRoutine(category, routine: routine)
    }
    
    /// Remove a category from a routine
    func removeCategoryFromRoutine(_ category: NSManagedObject, routine: NSManagedObject) {
        // CategoryService.shared.removeCategoryFromRoutine(category, routine: routine)
    }
    
    /// Get all available categories
    func getAllCategories() -> [NSManagedObject] {
        let request: NSFetchRequest<NSManagedObject> = NSFetchRequest(entityName: "Category")
        request.sortDescriptors = [NSSortDescriptor(key: "displayOrder", ascending: true)]
        return (try? viewContext.fetch(request)) ?? []
    }
    
    /// Get skills for a specific category in a routine
    func getSkillsForCategory(_ category: NSManagedObject, in routine: NSManagedObject) -> [NSManagedObject] {
        let allSkills = routine.mutableSetValue(forKey: "skills").allObjects as? [NSManagedObject] ?? []
        return allSkills.filter { skill in
            (skill.value(forKey: "category") as? NSManagedObject)?.objectID == category.objectID
        }
    }
    
    // MARK: - Helper Methods
    
    func getRoutineTeam(_ routine: NSManagedObject) -> NSManagedObject? { 
        routine.value(forKey: "team") as? NSManagedObject 
    }
    
    func getRoutineSections(_ routine: NSManagedObject) -> [String] { 
        // Section names retrieval will be implemented when needed
        [] 
    }
    
    func getSkills(for sectionName: String, in routine: NSManagedObject) -> [NSManagedObject] { 
        // Skills retrieval will be implemented when needed
        [] 
    }
    
    // MARK: - Form Management
    
    func resetRoutineForm() {
        clearError()
        setLoading(false)
        showingAddRoutine = false
    }

    func addRoutine(to team: Team) async {
        setLoading(true)
        let teamID = team.objectID
        let context = viewContext // Capture context before async
        
        do {
            try await context.perform {
                // Fetch the team in the background context
                guard let teamInContext = try? context.existingObject(with: teamID) as? Team else {
                    return
                }
                
                // Create a new routine
                let routine = Routine(context: context)
                routine.team = teamInContext
                
                // Set the routine for the team
                teamInContext.routine = routine
                
                // Save the context
                try context.save()
            }
            setLoading(false)
        } catch {
            setError("Failed to create routine: \(error.localizedDescription)")
        }
    }
}
