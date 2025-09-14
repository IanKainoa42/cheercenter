import Foundation
import CoreData
import SwiftUI

/// Centralized Core Data service for managing all database operations
@MainActor
class CoreDataService: ObservableObject {
    static let shared = CoreDataService()
    
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private let persistenceController: PersistenceController
    private let context: NSManagedObjectContext
    
    private init(persistenceController: PersistenceController = PersistenceController.shared) {
        self.persistenceController = persistenceController
        self.context = persistenceController.container.viewContext
    }
    
    // MARK: - Generic CRUD Operations
    
    /// Create a new entity with the given name and attributes
    func createEntity(entityName: String, attributes: [String: Any]) -> NSManagedObject? {
        guard let entity = NSEntityDescription.entity(forEntityName: entityName, in: context) else {
            errorMessage = "Failed to create entity: \(entityName)"
            return nil
        }
        
        let managedObject = NSManagedObject(entity: entity, insertInto: context)
        
        for (key, value) in attributes {
            managedObject.setValue(value, forKey: key)
        }
        
        return managedObject
    }
    
    /// Fetch entities with optional predicate and sort descriptors
    func fetchEntities<T: NSManagedObject>(
        entityName: String,
        predicate: NSPredicate? = nil,
        sortDescriptors: [NSSortDescriptor]? = nil
    ) -> [T] {
        let request = NSFetchRequest<T>(entityName: entityName)
        request.predicate = predicate
        request.sortDescriptors = sortDescriptors
        
        do {
            return try context.fetch(request)
        } catch {
            errorMessage = "Failed to fetch \(entityName): \(error.localizedDescription)"
            return []
        }
    }
    
    /// Update an entity with new attributes
    func updateEntity(_ entity: NSManagedObject, attributes: [String: Any]) {
        for (key, value) in attributes {
            entity.setValue(value, forKey: key)
        }
    }
    
    /// Delete an entity
    func deleteEntity(_ entity: NSManagedObject) {
        context.delete(entity)
    }
    
    /// Save the context
    func saveContext() {
        do {
            try context.save()
        } catch {
            errorMessage = "Failed to save context: \(error.localizedDescription)"
        }
    }
    
    // MARK: - Async Operations
    
    /// Perform a Core Data operation on a background context
    func performBackgroundTask<T>(_ task: @escaping (NSManagedObjectContext) throws -> T) async -> Result<T, Error> {
        return await withCheckedContinuation { continuation in
            let backgroundContext = persistenceController.container.newBackgroundContext()
            
            backgroundContext.perform {
                do {
                    let result = try task(backgroundContext)
                    try backgroundContext.save()
                    continuation.resume(returning: .success(result))
                } catch {
                    continuation.resume(returning: .failure(error))
                }
            }
        }
    }
    
    /// Perform a Core Data operation on the main context
    func performMainTask<T>(_ task: @escaping (NSManagedObjectContext) throws -> T) async -> Result<T, Error> {
        return await withCheckedContinuation { continuation in
            context.perform {
                do {
                    let result = try task(self.context)
                    try self.context.save()
                    continuation.resume(returning: .success(result))
                } catch {
                    continuation.resume(returning: .failure(error))
                }
            }
        }
    }
    
    // MARK: - Entity-Specific Operations
    
    /// Create a new team
    func createTeam(name: String, level: Int = 1) -> NSManagedObject? {
        let attributes: [String: Any] = [
            "id": UUID(),
            "name": name,
            "level": Int16(level),
            "createdDate": Date()
        ]
        return createEntity(entityName: "Team", attributes: attributes)
    }
    
    /// Create a new athlete
    func createAthlete(name: String, team: NSManagedObject) -> NSManagedObject? {
        let attributes: [String: Any] = [
            "id": UUID(),
            "name": name,
            "team": team
        ]
        return createEntity(entityName: "Athlete", attributes: attributes)
    }
    
    /// Create a new routine
    func createRoutine(team: NSManagedObject) -> NSManagedObject? {
        let attributes: [String: Any] = [
            "id": UUID(),
            "createdDate": Date(),
            "team": team
        ]
        return createEntity(entityName: "Routine", attributes: attributes)
    }
    
    /// Create a new section
    func createSection(name: String, order: Int, routine: NSManagedObject) -> NSManagedObject? {
        let attributes: [String: Any] = [
            "id": UUID(),
            "name": name,
            "order": Int16(order),
            "routine": routine
        ]
        return createEntity(entityName: "Section", attributes: attributes)
    }
    
    /// Create a new skill
    func createSkill(name: String, difficulty: String, section: NSManagedObject, isSequence: Bool = false, sequenceSkills: String? = nil) -> NSManagedObject? {
        var attributes: [String: Any] = [
            "id": UUID(),
            "name": name,
            "difficulty": difficulty,
            "isSequence": isSequence,
            "section": section
        ]
        
        if let sequenceSkills = sequenceSkills {
            attributes["sequenceSkills"] = sequenceSkills
        }
        
        return createEntity(entityName: "Skill", attributes: attributes)
    }
    
    /// Create a new stunt group
    func createStuntGroup(name: String, team: NSManagedObject) -> NSManagedObject? {
        let attributes: [String: Any] = [
            "id": UUID(),
            "name": name,
            "createdDate": Date(),
            "team": team
        ]
        return createEntity(entityName: "StuntGroup", attributes: attributes)
    }
    
    // MARK: - Validation
    
    /// Validate that a name is not empty
    func validateName(_ name: String) -> Bool {
        return !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    
    /// Validate that a team doesn't already have a routine
    func validateTeamHasNoRoutine(_ team: NSManagedObject) -> Bool {
        return team.value(forKey: "routine") == nil
    }
    
    // MARK: - Error Handling
    
    func clearError() {
        errorMessage = nil
    }
    
    func setError(_ message: String) {
        errorMessage = message
    }
}

// MARK: - Extensions for Common Operations

extension CoreDataService {
    /// Get all teams sorted by name
    func getAllTeams() -> [NSManagedObject] {
        let sortDescriptor = NSSortDescriptor(key: "name", ascending: true)
        return fetchEntities(entityName: "Team", sortDescriptors: [sortDescriptor])
    }
    
    /// Get all athletes for a team
    func getAthletes(for team: NSManagedObject) -> [NSManagedObject] {
        let predicate = NSPredicate(format: "team == %@", team)
        let sortDescriptor = NSSortDescriptor(key: "name", ascending: true)
        return fetchEntities(entityName: "Athlete", predicate: predicate, sortDescriptors: [sortDescriptor])
    }
    
    /// Get all sections for a routine
    func getSections(for routine: NSManagedObject) -> [NSManagedObject] {
        let predicate = NSPredicate(format: "routine == %@", routine)
        let sortDescriptor = NSSortDescriptor(key: "order", ascending: true)
        return fetchEntities(entityName: "Section", predicate: predicate, sortDescriptors: [sortDescriptor])
    }
    
    /// Get all skills for a section
    func getSkills(for section: NSManagedObject) -> [NSManagedObject] {
        let predicate = NSPredicate(format: "section == %@", section)
        let sortDescriptor = NSSortDescriptor(key: "name", ascending: true)
        return fetchEntities(entityName: "Skill", predicate: predicate, sortDescriptors: [sortDescriptor])
    }
    
    /// Get all stunt groups for a team
    func getStuntGroups(for team: NSManagedObject) -> [NSManagedObject] {
        let predicate = NSPredicate(format: "team == %@", team)
        let sortDescriptor = NSSortDescriptor(key: "name", ascending: true)
        return fetchEntities(entityName: "StuntGroup", predicate: predicate, sortDescriptors: [sortDescriptor])
    }
}
