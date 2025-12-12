//
//  CoreDataSafetyUtils.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import CoreData
import Foundation

/// Utility functions for safe Core Data object access and relationship handling
struct CoreDataSafetyUtils {
    /// Validates that a Core Data object is safe to use
    static func isValidObject<T: NSManagedObject>(_ object: T?) -> Bool {
        guard let object = object else { return false }

        // Check if the object is in a valid state
        // guard !object.isFault else { return false } // Faults are valid states in Core Data (lazy loading)
        guard !object.isDeleted else { return false }
        guard object.managedObjectContext != nil else { return false }

        // Additional validation: ensure the object can be accessed safely
        // Check if the object is still valid by testing basic properties
        guard object.objectID.isTemporaryID == false else { return false }

        // Try to access entity name safely
        guard object.entity.name != nil else { return false }

        // Additional safety check: ensure the object ID is valid
        // Note: uriRepresentation() doesn't throw, but we'll keep this for future safety
        _ = object.objectID.uriRepresentation()

        return true
    }

    /// Safely extracts objects from a Core Data relationship
    static func safeGetObjects<T: NSManagedObject>(_ relationship: NSSet?, as type: T.Type) -> Set<
        T
    >? {
        guard let relationship = relationship else { return nil }

        // Convert to array first to avoid potential issues with NSSet iteration
        let objectsArray = relationship.allObjects

        // Filter and validate each object
        let validObjects = objectsArray.compactMap { object -> T? in
            // Additional safety: ensure object is not nil
            guard let obj = object as? NSObject else {
                // Only log in debug mode to reduce noise
                #if DEBUG
                    AppLogger.warning(
                        "CoreDataSafetyUtils: Warning: object is not NSObject", category: .coreData)
                #endif
                return nil
            }

            // Additional safety: ensure object is the expected type
            guard let typedObject = obj as? T else {
                // Only log in debug mode to reduce noise
                #if DEBUG
                    AppLogger.warning(
                        "CoreDataSafetyUtils: Warning: object is not \(T.self)", category: .coreData
                    )
                #endif
                return nil
            }

            // Additional safety: ensure the object is valid and not corrupted
            guard isValidObject(typedObject) else {
                // Only log in debug mode to reduce noise, and make it more informative
                #if DEBUG
                    AppLogger.warning(
                        "CoreDataSafetyUtils: Warning: \(T.self) object is invalid (fault: \(typedObject.isFault), deleted: \(typedObject.isDeleted), context: \(typedObject.managedObjectContext != nil))",
                        category: .coreData)
                #endif
                return nil
            }

            // Additional safety: ensure the object can be safely used in a Set
            _ = typedObject.objectID
            return typedObject
        }

        return Set(validObjects)
    }

    /// Safely gets the count of a Core Data relationship
    static func safeGetRelationshipCount(_ relationship: NSSet?) -> Int {
        guard let relationship = relationship else { return 0 }

        // Convert to array and count valid objects
        let objectsArray = relationship.allObjects

        let validObjects = objectsArray.compactMap { object -> NSManagedObject? in
            // Additional safety: ensure object is not nil and is NSManagedObject
            guard let managedObject = object as? NSManagedObject else {
                // Only log in debug mode to reduce noise
                #if DEBUG
                    AppLogger.warning(
                        "CoreDataSafetyUtils: Warning: object is not NSManagedObject in safeGetRelationshipCount",
                        category: .coreData)
                #endif
                return nil
            }
            return isValidObject(managedObject) ? managedObject : nil
        }

        return validObjects.count
    }

    /// Safely accesses a Core Data relationship with error handling
    static func safeAccessRelationship<T>(_ block: () throws -> T) -> T? {
        do {
            return try block()
        } catch {
            // Only log in debug mode to reduce noise
            #if DEBUG
                AppLogger.error(
                    "CoreDataSafetyUtils: Core Data relationship access error: \(error.localizedDescription)",
                    category: .coreData)
            #endif
            return nil
        }
    }

    /// Safely gets an object ID from a Core Data object
    static func safeGetObjectID<T: NSManagedObject>(_ object: T?) -> NSManagedObjectID? {
        guard let object = object else { return nil }

        // Validate the object first
        guard isValidObject(object) else { return nil }

        // Additional validation: ensure the object ID is valid
        let objectID = object.objectID
        guard !objectID.isTemporaryID else { return nil }

        // Test if the object ID can be safely used
        // Note: uriRepresentation() doesn't throw, but we'll keep this for future safety
        _ = objectID.uriRepresentation()

        return objectID
    }

    /// Safely compares two Core Data objects using their objectID
    /// This prevents NSInvalidArgumentException crashes that occur when directly comparing Core Data objects
    static func safeObjectComparison<T: NSManagedObject, U: NSManagedObject>(
        _ object1: T?, _ object2: U?
    ) -> Bool {
        guard let obj1 = object1, let obj2 = object2 else { return false }

        // Validate both objects before comparison
        guard isValidObject(obj1) && isValidObject(obj2) else { return false }

        // Get safe object IDs
        guard let id1 = safeGetObjectID(obj1), let id2 = safeGetObjectID(obj2) else { return false }

        // Compare using safe object IDs
        return id1 == id2
    }

    /// Safely checks if a Core Data object is contained in a set
    /// This prevents NSInvalidArgumentException crashes when checking set membership
    static func safeSetContains<T: NSManagedObject>(_ set: NSSet?, _ object: T?) -> Bool {
        guard let set = set, let object = object else { return false }

        // Validate the object before checking membership
        guard isValidObject(object) else { return false }

        // Get safe object ID
        guard let objectId = safeGetObjectID(object) else { return false }

        // Check membership using safe objectID comparison
        return set.contains { element in
            guard let managedObject = element as? NSManagedObject else { return false }
            guard isValidObject(managedObject) else { return false }
            guard let elementId = safeGetObjectID(managedObject) else { return false }
            return elementId == objectId
        }
    }

    /// Safely accesses a string property on a Core Data object
    /// This prevents NSIndirectTaggedPointerString errors when accessing string attributes
    static func safeGetString<T: NSManagedObject>(_ object: T?, keyPath: KeyPath<T, String?>)
        -> String?
    {
        guard let object = object else { return nil }

        // Validate the object first
        guard isValidObject(object) else { return nil }

        // Access the string property directly - this is safe after validation
        return object[keyPath: keyPath]
    }
}
