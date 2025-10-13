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
class RoutineViewModel: ObservableObject {
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var showingAddRoutine = false
    
    let coreDataService: NSManagedObjectContext
    
    init(coreDataService: NSManagedObjectContext? = nil) {
        // Use the provided context or get the main context from PersistenceController
        if let providedContext = coreDataService {
            self.coreDataService = providedContext
        } else {
            // Get the main context from PersistenceController to ensure proper setup
            self.coreDataService = PersistenceController.shared.container.viewContext
        }
    }
    
    // MARK: - BaseViewModel Methods
    
    func clearError() {
        errorMessage = nil
    }
    
    func setLoading(_ loading: Bool) {
        isLoading = loading
        if loading {
            clearError()
        }
    }
    
    func setError(_ message: String) {
        errorMessage = message
        isLoading = false
    }
    
    func validateNotEmpty(_ value: String, fieldName: String) -> String? {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "\(fieldName) cannot be empty" : nil
    }
    
    func performCoreDataOperationAndSave<T>(
        operation: @escaping (NSManagedObjectContext) throws -> T,
        onSuccess: @escaping (T) -> Void = { _ in },
        onError: @escaping (Error) -> Void = { _ in }
    ) async {
        setLoading(true)
        
        // Use background context for thread safety
        do {
            let result = try await BackgroundContextPool.shared.performWithBackgroundContextAndSave(operation: operation)
            onSuccess(result)
            setLoading(false)
        } catch {
            setError("Database operation failed: \(error.localizedDescription)")
            onError(error)
        }
    }
    
    func createEntity<T: NSManagedObject>(
        entityName: String,
        context: NSManagedObjectContext,
        configure: (T) -> Void
    ) throws -> T {
        guard let entity = NSEntityDescription.entity(forEntityName: entityName, in: context) else {
            throw NSError(domain: "RoutineViewModel", code: 1001, userInfo: [NSLocalizedDescriptionKey: "Failed to create \(entityName) entity"])
        }
        
        let object = T(entity: entity, insertInto: context)
        configure(object)
        return object
    }
    
    // CategoryService integration for routine categorization
    private func getCategory(by name: String) -> NSManagedObject? {
        let request: NSFetchRequest<NSManagedObject> = NSFetchRequest(entityName: "Category")
        request.predicate = NSPredicate(format: "name == %@", name)
        return try? coreDataService.fetch(request).first
    }
    
    func addRoutine(to team: NSManagedObject, sections: [String] = ["Opening"], categories: [String] = []) async {
        // Check if team already has a routine (USASF rule: one routine per team)
        if team.value(forKey: "routine") != nil {
            setError("Team already has a routine")
            return
        }
        
        await performCoreDataOperationAndSave(
            operation: { context in
                let routine = try self.createEntity(
                    entityName: "Routine",
                    context: context
                ) { routine in
                    routine.setValue(UUID(), forKey: "id")
                    routine.setValue(Date(), forKey: "createdDate")
                    routine.setValue(context.object(with: team.objectID), forKey: "team")
                }

                // Add categories to the routine if specified
                for categoryName in categories {
                    if let category = self.getCategory(by: categoryName) {
                        let categories = routine.mutableSetValue(forKey: "categories")
                        categories.add(category)
                    }
                }

                // Sections are now created implicitly when skills are added
                // Just create the routine with the specified sections ready for skills
                return routine
            },
            onSuccess: { (_: NSManagedObject) in
                self.showingAddRoutine = false
            }
        )
    }
    
    func deleteRoutine(_ routine: NSManagedObject) async {
        await performCoreDataOperationAndSave(
            operation: { context in
                let routineInContext = context.object(with: routine.objectID)
                context.delete(routineInContext)
                return ()
            }
        )
    }
    
    // MARK: - Section Management (now using metadata)
    
    func addSection(to routine: NSManagedObject, name: String) {
        // Sections are created implicitly when skills are added
        // This method exists for API compatibility
    }
    
    func deleteSection(named sectionName: String, in routine: NSManagedObject) {
        // Section deletion will be implemented when needed
    }
    
    func reorderSections(in routine: NSManagedObject, newOrder: [String]) {
        // Section reordering will be implemented when needed
    }
    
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
        return (try? coreDataService.fetch(request)) ?? []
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
        return [] 
    }
    
    func getSkills(for sectionName: String, in routine: NSManagedObject) -> [NSManagedObject] { 
        // Skills retrieval will be implemented when needed
        return [] 
    }
    
    // MARK: - Form Management
    
    func resetForm() {
        showingAddRoutine = false
    }
}
