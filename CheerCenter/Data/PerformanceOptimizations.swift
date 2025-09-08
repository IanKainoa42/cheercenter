import Foundation
import CoreData
import SwiftUI

/// Performance optimization guidelines and utilities for CheerCenter
struct PerformanceOptimizations {
    
    // MARK: - Core Data Best Practices
    
    /// Configure Core Data stack for optimal performance
    static func configureCoreDataStack() {
        let container = PersistenceController.shared.container
        
        // Enable automatic lightweight migration
        if let storeDescription = container.persistentStoreDescriptions.first {
            storeDescription.shouldMigrateStoreAutomatically = true
            storeDescription.shouldInferMappingModelAutomatically = true
            
            // Performance optimizations
            storeDescription.setOption(true as NSNumber, forKey: NSPersistentStoreRemoteChangeNotificationPostOptionKey)
            storeDescription.setOption(true as NSNumber, forKey: NSPersistentHistoryTrackingKey)
        }
        
        // Configure view context
        container.viewContext.automaticallyMergesChangesFromParent = true
        container.viewContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
        
        // Performance monitoring
        #if DEBUG
        container.viewContext.shouldDeleteInaccessibleFaults = true
        #endif
    }
    
    // MARK: - FetchRequest Optimizations
    
    /// Create optimized fetch request with proper indexing
    static func createOptimizedFetchRequest<T: NSManagedObject>(
        entity: T.Type,
        predicate: NSPredicate? = nil,
        sortDescriptors: [NSSortDescriptor] = [],
        fetchLimit: Int? = nil,
        fetchOffset: Int = 0
    ) -> NSFetchRequest<T> {
        let request = T.fetchRequest() as! NSFetchRequest<T>
        
        if let predicate = predicate {
            request.predicate = predicate
        }
        
        if !sortDescriptors.isEmpty {
            request.sortDescriptors = sortDescriptors
        }
        
        if let limit = fetchLimit {
            request.fetchLimit = limit
        }
        
        if fetchOffset > 0 {
            request.fetchOffset = fetchOffset
        }
        
        // Performance optimizations
        request.returnsObjectsAsFaults = false
        request.relationshipKeyPathsForPrefetching = []
        
        return request
    }
    
    // MARK: - Memory Management
    
    /// Clear Core Data cache when memory pressure is detected
    static func handleMemoryPressure() {
        let context = PersistenceController.shared.container.viewContext
        
        // Reset context to clear faulted objects
        context.reset()
        
        // Clear performance manager cache
        PerformanceManager.shared.clearCache()
        
        print("Memory pressure handled - caches cleared")
    }
    
    // MARK: - Batch Operations
    
    /// Perform batch operations efficiently
    static func performBatchOperation<T: NSManagedObject>(
        entity: T.Type,
        operation: @escaping (NSManagedObjectContext) -> Void,
        completion: @escaping (Result<Void, Error>) -> Void
    ) {
        let backgroundContext = PersistenceController.shared.container.newBackgroundContext()
        
        backgroundContext.perform {
            do {
                operation(backgroundContext)
                try backgroundContext.save()
                
                DispatchQueue.main.async {
                    completion(.success(()))
                }
            } catch {
                DispatchQueue.main.async {
                    completion(.failure(error))
                }
            }
        }
    }
}

// MARK: - Performance Monitoring

#if DEBUG
extension PerformanceOptimizations {
    /// Start performance monitoring for debugging
    static func startPerformanceMonitoring() {
        // Monitor Core Data operations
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
                    print("📊 Core Data Save: +\(inserted) ~\(updated) -\(deleted)")
                }
            }
        }
        
        // Monitor memory usage
        Timer.scheduledTimer(withTimeInterval: 30.0, repeats: true) { _ in
            let memoryUsage = getMemoryUsage()
            print("📊 Memory Usage: \(memoryUsage) MB")
            
            if memoryUsage > 100 { // 100MB threshold
                handleMemoryPressure()
            }
        }
    }
    
    /// Get current memory usage in MB
    private static func getMemoryUsage() -> Double {
        var info = mach_task_basic_info()
        var count = mach_msg_type_number_t(MemoryLayout<mach_task_basic_info>.size)/4
        
        let kerr: kern_return_t = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: 1) {
                task_info(mach_task_self_,
                         task_flavor_t(MACH_TASK_BASIC_INFO),
                         $0,
                         &count)
            }
        }
        
        if kerr == KERN_SUCCESS {
            return Double(info.resident_size) / 1024.0 / 1024.0
        } else {
            return 0.0
        }
    }
}
#endif

// MARK: - View Performance Utilities

extension View {
    /// Apply performance optimizations to views
    func performanceOptimized() -> some View {
        self
            .drawingGroup() // Rasterize complex views
            .clipped() // Prevent overdraw
    }
    
    /// Lazy loading for large lists
    func lazyLoad<T: Identifiable>(
        items: [T],
        pageSize: Int = 20,
        @ViewBuilder content: @escaping (T) -> some View
    ) -> some View {
        LazyVStack {
            ForEach(Array(items.prefix(pageSize)), id: \.id) { item in
                content(item)
            }
        }
    }
}
