import Foundation
import CoreData
import SwiftUI

/// Performance manager to handle caching and optimize Core Data operations
class PerformanceManager: ObservableObject {
    static let shared = PerformanceManager()
    
    private var skillCountCache: [NSManagedObjectID: Int] = [:]
    private var lastCacheUpdate: Date = Date()
    private let cacheValidityDuration: TimeInterval = 30 // 30 seconds
    
    private init() {}
    
    /// Get cached skill count for a section, or fetch if not cached
    func getSkillCount(for section: Section) -> Int {
        let now = Date()
        
        // Check if cache is still valid
        if now.timeIntervalSince(lastCacheUpdate) > cacheValidityDuration {
            clearCache()
        }
        
        // Return cached value if available
        if let cachedCount = skillCountCache[section.objectID] {
            return cachedCount
        }
        
        // Fetch and cache the count
        let count = fetchSkillCount(for: section)
        skillCountCache[section.objectID] = count
        return count
    }
    
    /// Fetch skill count from Core Data
    private func fetchSkillCount(for section: Section) -> Int {
        guard let context = section.managedObjectContext else { return 0 }
        
        let request: NSFetchRequest<Skill> = Skill.fetchRequest()
        request.predicate = NSPredicate(format: "section == %@", section)
        request.resultType = .countResultType
        
        do {
            return try context.count(for: request)
        } catch {
            print("Failed to fetch skill count: \(error)")
            return 0
        }
    }
    
    /// Clear the cache
    func clearCache() {
        skillCountCache.removeAll()
        lastCacheUpdate = Date()
    }
    
    /// Invalidate cache for a specific section
    func invalidateCache(for section: Section) {
        skillCountCache.removeValue(forKey: section.objectID)
    }
    
    /// Batch update skill counts for multiple sections
    func updateSkillCounts(for sections: [Section]) {
        guard let context = sections.first?.managedObjectContext else { return }
        
        let request: NSFetchRequest<NSFetchRequestResult> = NSFetchRequest(entityName: "Skill")
        request.propertiesToGroupBy = ["section"]
        request.propertiesToFetch = ["section", NSExpression(forFunction: "count:", arguments: [NSExpression(forKeyPath: "objectID")])]
        request.resultType = .dictionaryResultType
        
        do {
            let results = try context.fetch(request) as? [[String: Any]]
            
            for result in results ?? [] {
                if let section = result["section"] as? Section,
                   let count = result["count"] as? Int {
                    skillCountCache[section.objectID] = count
                }
            }
        } catch {
            print("Failed to batch update skill counts: \(error)")
        }
    }
}

/// Extension to add performance monitoring
extension PerformanceManager {
    /// Monitor Core Data performance
    func startPerformanceMonitoring() {
        #if DEBUG
        NotificationCenter.default.addObserver(
            forName: .NSManagedObjectContextDidSave,
            object: nil,
            queue: .main
        ) { notification in
            if let context = notification.object as? NSManagedObjectContext {
                let inserted = context.insertedObjects.count
                let updated = context.updatedObjects.count
                let deleted = context.deletedObjects.count
                
                if inserted > 0 || updated > 0 || deleted > 0 {
                    print("Core Data Save: +\(inserted) ~\(updated) -\(deleted)")
                }
            }
        }
        #endif
    }
    
    /// Stop performance monitoring
    func stopPerformanceMonitoring() {
        #if DEBUG
        NotificationCenter.default.removeObserver(self, name: .NSManagedObjectContextDidSave, object: nil)
        #endif
    }
}
