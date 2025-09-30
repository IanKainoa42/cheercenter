import SwiftUI
import CoreData

struct PositionWarningView: View {
    let athlete: Athlete?
    let role: StuntRole
    let groups: Set<StuntGroup>?
    
    // Disabled caching to avoid Core Data relationship issues
    // @State private var cachedExistingGroups: Set<StuntGroup>?
    // @State private var lastAthleteID: NSManagedObjectID?
    
    init(athlete: Athlete?, role: StuntRole, groups: Set<StuntGroup>?) {
        self.athlete = athlete
        self.role = role
        self.groups = groups
    }
    
    var body: some View {
        Group {
            if let athlete = athlete, isValidAthlete(athlete) {
                let conflict = hasConflictWithFallback(for: athlete, in: role)
                if conflict.hasConflict {
                    ConflictWarningView(
                        message: conflictMessage(for: athlete, in: role, conflictCount: conflict.conflictCount)
                    )
                }
            }
        }
        // Disabled caching to avoid Core Data relationship issues
        // .onAppear {
        //     updateCachedGroupsIfNeeded()
        // }
        // .onChange(of: athlete?.objectID) { _, _ in
        //     updateCachedGroupsIfNeeded()
        // }
    }
    
    /// Main conflict detection with fallback
    private func hasConflictWithFallback(for athlete: Athlete, in role: StuntRole) -> (hasConflict: Bool, conflictCount: Int) {
        // Use the safer fallback method directly to avoid relationship access issues
        return hasConflictFallback(for: athlete, in: role)
    }
    
    // MARK: - Helper Methods
    
    /// Validates that an athlete object is safe to use
    private func isValidAthlete(_ athlete: Athlete) -> Bool {
        return CoreDataSafetyUtils.isValidObject(athlete)
    }
    
    // Disabled caching to avoid Core Data relationship issues
    // private func updateCachedGroupsIfNeeded() {
    //     guard let athlete = athlete, isValidAthlete(athlete) else {
    //         cachedExistingGroups = nil
    //         lastAthleteID = nil
    //         return
    //     }
    //     
    //     let currentAthleteID = athlete.objectID
    //     if lastAthleteID != currentAthleteID {
    //         lastAthleteID = currentAthleteID
    //         cachedExistingGroups = computeExistingGroups(for: athlete, in: role)
    //     }
    // }
    
    /// Checks if athlete has conflicts in the given role
    private func hasConflict(for athlete: Athlete, in role: StuntRole) -> (hasConflict: Bool, conflictCount: Int) {
        do {
            // Double-check athlete validity before proceeding
            guard isValidAthlete(athlete) else { return (false, 0) }
            
            // Use the safer direct fetch method instead of relationship access
            let existingGroups = try fetchStuntGroupsForAthlete(athlete, in: role)
            guard let existingGroups = existingGroups else { return (false, 0) }
            
            // Filter out the current group being edited (if provided) and validate each group
            let conflictingGroups = existingGroups.compactMap { group -> StuntGroup? in
                // Validate the group object before using it
                guard CoreDataSafetyUtils.isValidObject(group) else { return nil }
                
                // Additional safety check: ensure group is actually a StuntGroup
                guard group is StuntGroup else { return nil }
                
                // If groups parameter is provided, exclude the current group being edited
                if let groups = groups {
                    // Additional safety check: ensure groups is actually a Set<StuntGroup>
                    guard groups is Set<StuntGroup> else { return group }
                    
                    // Use a safer comparison method instead of contains
                    let isExcluded = groups.contains { existingGroup in
                        CoreDataSafetyUtils.isValidObject(existingGroup) && 
                        existingGroup.objectID == group.objectID
                    }
                    return isExcluded ? nil : group
                }
                return group
            }
            
            return (conflictingGroups.count > 0, conflictingGroups.count)
        } catch {
            // If any error occurs, assume no conflict to prevent crashes
            print("Error in hasConflict: \(error)")
            return (false, 0)
        }
    }
    
    /// Fallback method: simple count-based conflict detection
    private func hasConflictFallback(for athlete: Athlete, in role: StuntRole) -> (hasConflict: Bool, conflictCount: Int) {
        do {
            guard isValidAthlete(athlete) else { return (false, 0) }
            
            // Use the direct fetch method instead of relationship access
            let count = try getStuntGroupCountForAthlete(athlete, in: role)
            return (count > 0, count)
        } catch {
            print("Error in hasConflictFallback: \(error)")
            return (false, 0)
        }
    }
    
    /// Get count of StuntGroups for athlete in specific role using direct fetch
    private func getStuntGroupCountForAthlete(_ athlete: Athlete, in role: StuntRole) throws -> Int {
        guard let context = athlete.managedObjectContext else { return 0 }
        
        let request = NSFetchRequest<StuntGroup>(entityName: "StuntGroup")
        
        // Build predicate based on role
        let rolePredicate: NSPredicate
        switch role {
        case .flyer:
            rolePredicate = NSPredicate(format: "flyer == %@", athlete)
        case .spotter:
            rolePredicate = NSPredicate(format: "spotter == %@", athlete)
        case .mainBase:
            rolePredicate = NSPredicate(format: "mainBase == %@", athlete)
        case .sideBase:
            rolePredicate = NSPredicate(format: "sideBase == %@", athlete)
        case .frontSpot:
            rolePredicate = NSPredicate(format: "frontSpot == %@", athlete)
        }
        
        request.predicate = rolePredicate
        
        do {
            let groups = try context.fetch(request)
            return groups.compactMap { group in
                CoreDataSafetyUtils.isValidObject(group) ? group : nil
            }.count
        } catch {
            print("Error fetching StuntGroup count for athlete: \(error)")
            return 0
        }
    }
    
    /// Computes existing groups for an athlete in a specific role
    private func computeExistingGroups(for athlete: Athlete, in role: StuntRole) -> Set<StuntGroup>? {
        do {
            // Additional safety: ensure athlete is still valid
            guard isValidAthlete(athlete) else { return nil }
            
            // Use a safer approach: fetch all StuntGroups and filter by athlete
            // This avoids the potentially corrupted relationship access
            return try fetchStuntGroupsForAthlete(athlete, in: role)
        } catch {
            // If we can't safely access the relationship, return nil
            print("Error in computeExistingGroups: \(error)")
            return nil
        }
    }
    
    /// Safer alternative: fetch StuntGroups by querying the context instead of using relationships
    private func fetchStuntGroupsForAthlete(_ athlete: Athlete, in role: StuntRole) throws -> Set<StuntGroup>? {
        guard let context = athlete.managedObjectContext else { return nil }
        
        let request = NSFetchRequest<StuntGroup>(entityName: "StuntGroup")
        
        // Build predicate based on role
        let rolePredicate: NSPredicate
        switch role {
        case .flyer:
            rolePredicate = NSPredicate(format: "flyer == %@", athlete)
        case .spotter:
            rolePredicate = NSPredicate(format: "spotter == %@", athlete)
        case .mainBase:
            rolePredicate = NSPredicate(format: "mainBase == %@", athlete)
        case .sideBase:
            rolePredicate = NSPredicate(format: "sideBase == %@", athlete)
        case .frontSpot:
            rolePredicate = NSPredicate(format: "frontSpot == %@", athlete)
        }
        
        request.predicate = rolePredicate
        
        do {
            let groups = try context.fetch(request)
            return Set(groups.compactMap { group in
                CoreDataSafetyUtils.isValidObject(group) ? group : nil
            })
        } catch {
            print("Error fetching StuntGroups for athlete: \(error)")
            return nil
        }
    }
    
    /// Safely extracts StuntGroup objects from a Core Data relationship
    private func safeGetStuntGroups(_ relationship: NSSet?) throws -> Set<StuntGroup>? {
        return CoreDataSafetyUtils.safeGetStuntGroups(relationship)
    }
    
    /// Generates conflict warning message
    private func conflictMessage(for athlete: Athlete, in role: StuntRole, conflictCount: Int) -> String {
        // Safety check for Core Data object validity
        guard isValidAthlete(athlete) else {
            return NSLocalizedString("This athlete", comment: "Fallback text for athlete name in conflict message")
        }
        
        let roleName = roleName(for: role)
        let athleteName = athlete.name ?? NSLocalizedString("This athlete", comment: "Fallback text for athlete name in conflict message")
        let groupText = conflictCount == 1 ? NSLocalizedString("group", comment: "Singular form of group") : NSLocalizedString("groups", comment: "Plural form of group")
        return "\(athleteName) is already a \(roleName) in \(conflictCount) other stunt \(groupText)"
    }
    
    /// Returns localized role name
    private func roleName(for role: StuntRole) -> String {
        switch role {
        case .flyer:
            return NSLocalizedString("Flyer", comment: "Stunt position name")
        case .spotter:
            return NSLocalizedString("Spotter", comment: "Stunt position name")
        case .mainBase:
            return NSLocalizedString("Main Base", comment: "Stunt position name")
        case .sideBase:
            return NSLocalizedString("Side Base", comment: "Stunt position name")
        case .frontSpot:
            return NSLocalizedString("Front Spot", comment: "Stunt position name")
        }
    }
}

#Preview {
    VStack(spacing: 16) {
        // Preview with conflict
        PositionWarningView(
            athlete: nil, // Would be a real athlete in practice
            role: .flyer,
            groups: nil
        )
        
        // Preview without conflict
        PositionWarningView(
            athlete: nil,
            role: .spotter,
            groups: nil
        )
    }
    .padding()
}
