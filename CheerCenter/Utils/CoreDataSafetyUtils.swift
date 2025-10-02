import Foundation
import CoreData

/// Utility functions for safe Core Data object access and relationship handling
struct CoreDataSafetyUtils {
    
    /// Validates that a Core Data object is safe to use
    static func isValidObject<T: NSManagedObject>(_ object: T?) -> Bool {
        guard let object = object else { return false }
        
        // Check if the object is in a valid state
        guard !object.isFault else { return false }
        guard !object.isDeleted else { return false }
        guard object.managedObjectContext != nil else { return false }
        
        // Additional validation: ensure the object can be accessed safely
        // Accessing objectID and entity.name are safe operations that don't throw
        _ = object.objectID
        _ = object.entity.name
        return true
    }
    
    /// Safely extracts objects from a Core Data relationship
    static func safeGetObjects<T: NSManagedObject>(_ relationship: NSSet?, as type: T.Type) -> Set<T>? {
        guard let relationship = relationship else { return nil }
        
        // Convert to array first to avoid potential issues with NSSet iteration
        let objectsArray = relationship.allObjects
        
        // Filter and validate each object
        let validObjects = objectsArray.compactMap { object -> T? in
            // Additional safety: ensure object is not nil
            guard let obj = object as? NSObject else { 
                print("Warning: object is not NSObject")
                return nil 
            }
            
            // Additional safety: ensure object is the expected type
            guard let typedObject = obj as? T else { 
                print("Warning: object is not \(T.self)")
                return nil 
            }
            
            // Additional safety: ensure the object is valid and not corrupted
            guard isValidObject(typedObject) else { 
                print("Warning: \(T.self) object is invalid")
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
                print("Warning: object is not NSManagedObject in safeGetRelationshipCount")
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
            // Log the error for debugging (in production, you might want to use a proper logging system)
            print("Core Data relationship access error: \(error)")
            return nil
        }
    }
    
    /// Safely gets an object ID from a Core Data object
    static func safeGetObjectID<T: NSManagedObject>(_ object: T?) -> NSManagedObjectID? {
        guard let object = object else { return nil }
        
        // Validate the object first
        guard isValidObject(object) else { return nil }
        
        // Safely access the objectID
        return object.objectID
    }
    
    /// Safely compares two Core Data objects using their objectID
    /// This prevents NSInvalidArgumentException crashes that occur when directly comparing Core Data objects
    static func safeObjectComparison<T: NSManagedObject, U: NSManagedObject>(_ object1: T?, _ object2: U?) -> Bool {
        guard let obj1 = object1, let obj2 = object2 else { return false }
        
        // Validate both objects before comparison
        guard isValidObject(obj1) && isValidObject(obj2) else { return false }
        
        // Compare using objectID to avoid Core Data crashes
        return obj1.objectID == obj2.objectID
    }
    
    /// Safely checks if a Core Data object is contained in a set
    /// This prevents NSInvalidArgumentException crashes when checking set membership
    static func safeSetContains<T: NSManagedObject>(_ set: NSSet?, _ object: T?) -> Bool {
        guard let set = set, let object = object else { return false }
        
        // Validate the object before checking membership
        guard isValidObject(object) else { return false }
        
        // Check membership using objectID comparison
        return set.contains { element in
            guard let managedObject = element as? NSManagedObject else { return false }
            return managedObject.objectID == object.objectID
        }
    }
    
    /// Safely accesses a string property on a Core Data object
    /// This prevents NSIndirectTaggedPointerString errors when accessing string attributes
    static func safeGetString<T: NSManagedObject>(_ object: T?, keyPath: KeyPath<T, String?>) -> String? {
        guard let object = object else { return nil }
        
        // Validate the object first
        guard isValidObject(object) else { return nil }
        
        // Access the string property directly - this is safe after validation
        return object[keyPath: keyPath]
    }
}

// MARK: - Athlete Name Formatting
// Utility for consistent, compact athlete name presentation.
// Default: "First L". If duplicates exist within a list for the same
// first name + last initial, expand to two letters: "First La".
struct AthleteNameFormatter {
    static func shortName(for athlete: NSManagedObject) -> String {
        // Safety check: ensure athlete object is valid before accessing properties
        guard CoreDataSafetyUtils.isValidObject(athlete) else {
            return "Invalid Athlete"
        }
        
        // Use safe string access to prevent NSIndirectTaggedPointerString errors
        let raw = athlete.value(forKey: "name") as? String ?? ""
        let (first, last) = splitName(raw)
        guard !first.isEmpty else { return raw.isEmpty ? "Unnamed Athlete" : raw }
        if let last, let initial = last.first {
            return "\(first) \(String(initial))"
        }
        return first
    }

    static func displayName(for athlete: NSManagedObject, among peers: [NSManagedObject]?) -> String {
        // Safety check: ensure athlete object is valid before accessing properties
        guard CoreDataSafetyUtils.isValidObject(athlete) else {
            return "Invalid Athlete"
        }
        
        guard let peers else { return shortName(for: athlete) }
        let map = displayNames(for: peers)
        return map[athlete.objectID] ?? shortName(for: athlete)
    }

    static func displayNames(for athletes: [NSManagedObject]) -> [NSManagedObjectID: String] {
        struct Parts { let first: String; let last: String? }
        var partsByID: [NSManagedObjectID: Parts] = [:]
        for a in athletes {
            // Safety check: ensure athlete object is valid before accessing properties
            guard CoreDataSafetyUtils.isValidObject(a) else { continue }
            // Use safe string access to prevent NSIndirectTaggedPointerString errors
            let name = a.value(forKey: "name") as? String ?? ""
            let (f, l) = splitName(name)
            partsByID[a.objectID] = Parts(first: f, last: l)
        }

        var groups: [String: [NSManagedObjectID]] = [:]
        for a in athletes {
            let p = partsByID[a.objectID]
            let key = "\(p?.first ?? "")|\(p?.last?.first.map(String.init) ?? "")"
            groups[key, default: []].append(a.objectID)
        }

        var result: [NSManagedObjectID: String] = [:]

        for a in athletes {
            let id = a.objectID
            guard let p = partsByID[id] else { continue }
            let base: String
            if let last = p.last, let initial = last.first {
                base = "\(p.first) \(String(initial))"
            } else {
                base = p.first
            }

            let key = "\(p.first)|\(p.last?.first.map(String.init) ?? "")"
            if let members = groups[key], members.count <= 1 {
                result[id] = base
                continue
            }

            if let last = p.last {
                let two = String(last.prefix(2))
                if !two.isEmpty {
                    result[id] = "\(p.first) \(two)"
                    continue
                }
            }

            result[id] = base
        }

        return result
    }

    private static func splitName(_ name: String) -> (String, String?) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return ("", nil) }

        // Handle "Last, First ..." explicitly
        if trimmed.contains(",") {
            let parts = trimmed.split(separator: ",", maxSplits: 1).map { $0.trimmingCharacters(in: .whitespaces) }
            let last = parts.first.map { String($0) } ?? ""
            let first = parts.count > 1 ? String(parts[1]) : ""
            return (first, last.isEmpty ? nil : last)
        }

        // User preference: names are entered as "Last First" (no comma)
        // Strategy: treat the first token as last name, the rest as first name
        let comps = trimmed.split(whereSeparator: { $0.isWhitespace }).map(String.init)
        guard !comps.isEmpty else { return ("", nil) }
        if comps.count == 1 {
            return (comps[0], nil)
        }
        let lastName = comps.first!
        let firstName = comps.dropFirst().joined(separator: " ")
        return (firstName, lastName)
    }
}
