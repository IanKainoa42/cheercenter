//
//  Persistence.swift
//  CheerCenter
//
//  Created by Ian Richardson on 9/5/25.
//

import CoreData

struct PersistenceController {
    static let shared = PersistenceController()

    @MainActor
    static let preview: PersistenceController = {
        let result = PersistenceController(inMemory: true)
        let viewContext = result.container.viewContext
        
        // Create sample teams and athletes for preview
        let team1 = Team(context: viewContext)
        team1.id = UUID()
        team1.name = "Sample Team 1"
        team1.createdDate = Date()
        
        let team2 = Team(context: viewContext)
        team2.id = UUID()
        team2.name = "Sample Team 2"
        team2.createdDate = Date()
        
        let athlete1 = Athlete(context: viewContext)
        athlete1.id = UUID()
        athlete1.name = "John Doe"
        athlete1.team = team1
        
        let athlete2 = Athlete(context: viewContext)
        athlete2.id = UUID()
        athlete2.name = "Jane Smith"
        athlete2.team = team1
        
        let athlete3 = Athlete(context: viewContext)
        athlete3.id = UUID()
        athlete3.name = "Mike Johnson"
        athlete3.team = team2
        
        do {
            try viewContext.save()
        } catch {
            // Replace this implementation with code to handle the error appropriately.
            // fatalError() causes the application to generate a crash log and terminate. You should not use this function in a shipping application, although it may be useful during development.
            let nsError = error as NSError
            fatalError("Unresolved error \(nsError), \(nsError.userInfo)")
        }
        return result
    }()

    let container: NSPersistentContainer

    init(inMemory: Bool = false) {
        container = NSPersistentContainer(name: "CheerCenter")
        if inMemory {
            container.persistentStoreDescriptions.first!.url = URL(fileURLWithPath: "/dev/null")
        }
        container.loadPersistentStores(completionHandler: { (storeDescription, error) in
            if let error = error as NSError? {
                // Replace this implementation with code to handle the error appropriately.
                // fatalError() causes the application to generate a crash log and terminate. You should not use this function in a shipping application, although it may be useful during development.

                /*
                 Typical reasons for an error here include:
                 * The parent directory does not exist, cannot be created, or disallows writing.
                 * The persistent store is not accessible, due to permissions or data protection when the device is locked.
                 * The device is out of space.
                 * The store could not be migrated to the current model version.
                 Check the error message to determine what the actual problem was.
                 */
                fatalError("Unresolved error \(error), \(error.userInfo)")
            }
        })
        container.viewContext.automaticallyMergesChangesFromParent = true
    }
}
