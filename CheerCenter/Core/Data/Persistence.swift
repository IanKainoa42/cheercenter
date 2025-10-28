//
//  Persistence.swift
//  CheerCenter
//
//  Created by Ian Richardson on 9/5/25.
//

import CoreData
import Foundation

struct PersistenceController {
    // MARK: - Constants
    
    private enum Constants {
        static let storeLoadTimeout: TimeInterval = 30.0 // 30 second timeout (increased to handle large databases)
        static let presetDataDelay: UInt64 = 1_000_000_000 // 1 second delay in nanoseconds
    }
    /// Lazy shared instance that only initializes when accessed
    /// During tests, this should NOT be accessed to prevent Core Data conflicts
    static let shared: PersistenceController = {
        // CRITICAL: Do not initialize during tests to prevent Core Data model conflicts
        // Tests should use SharedTestCoreDataStack instead
        guard !TestConfig.kIsRunningTests else {
            fatalError("""
                PersistenceController.shared should never be accessed during tests.
                This causes Core Data model conflicts.
                Use SharedTestCoreDataStack instead in your tests.
                """)
        }
        return PersistenceController()
    }()
    
    static let storeFailureNotification = Notification.Name("CoreDataStoreFailed")

    @MainActor
    static let preview: PersistenceController = {
        let result = PersistenceController(inMemory: true)
        let viewContext = result.container.viewContext
        
        // Create sample teams and athletes for preview
        guard let teamEntity = NSEntityDescription.entity(forEntityName: "Team", in: viewContext) else {
            fatalError("Failed to find Team entity description.")
        }
        let team1Object = NSManagedObject(entity: teamEntity, insertInto: viewContext)
        team1Object.setValue(UUID(), forKey: "id")
        team1Object.setValue("Sample Team 1", forKey: "name")
        team1Object.setValue(Date(), forKey: "createdDate")
        team1Object.setValue(1, forKey: "level")
        
        let team2Object = NSManagedObject(entity: teamEntity, insertInto: viewContext)
        team2Object.setValue(UUID(), forKey: "id")
        team2Object.setValue("Sample Team 2", forKey: "name")
        team2Object.setValue(Date(), forKey: "createdDate")
        team2Object.setValue(2, forKey: "level")
        
        guard let athleteEntity = NSEntityDescription.entity(forEntityName: "Athlete", in: viewContext) else {
            fatalError("Failed to find Athlete entity description.")
        }
        let athlete1Object = NSManagedObject(entity: athleteEntity, insertInto: viewContext)
        athlete1Object.setValue(UUID(), forKey: "id")
        athlete1Object.setValue("John Doe", forKey: "name")
        athlete1Object.setValue(team1Object, forKey: "team")
        
        let athlete2Object = NSManagedObject(entity: athleteEntity, insertInto: viewContext)
        athlete2Object.setValue(UUID(), forKey: "id")
        athlete2Object.setValue("Jane Smith", forKey: "name")
        athlete2Object.setValue(team1Object, forKey: "team")
        
        let athlete3Object = NSManagedObject(entity: athleteEntity, insertInto: viewContext)
        athlete3Object.setValue(UUID(), forKey: "id")
        athlete3Object.setValue("Mike Johnson", forKey: "name")
        athlete3Object.setValue(team2Object, forKey: "team")
        
        do {
            try viewContext.save()
        } catch {
            let nsError = error as NSError
            Logger.coreData("Preview context save failed: \(nsError) | info=\(nsError.userInfo)", level: .error)
        }
        return result
    }()

    let container: NSPersistentContainer

    init(inMemory: Bool = false, skipInitialization: Bool = false) {
        container = NSPersistentContainer(name: "CheerCenter")
        
        guard !skipInitialization else {
            setupSkipInitializationMode()
            return
        }
        
        setupStoreDescription(inMemory: inMemory)
        setupViewContext()
        setupNotificationObservers()
        loadPersistentStoreWithTimeout()
    }
    
    // MARK: - Setup Methods
    
    private func setupSkipInitializationMode() {
        #if DEBUG
        Logger.test("PersistenceController: Skipping initialization (test mode)")
        #endif
        // Create an in-memory store description but don't load it
        let description = NSPersistentStoreDescription()
        description.type = NSInMemoryStoreType
        description.url = URL(fileURLWithPath: "/dev/null")
        container.persistentStoreDescriptions = [description]
        // Do NOT call loadPersistentStores - this prevents conflicts
    }
    
    private func setupStoreDescription(inMemory: Bool) {
        guard let storeDescription = container.persistentStoreDescriptions.first else {
            fatalError("NSPersistentContainer is missing a store description.")
        }
        
        if inMemory {
            storeDescription.url = URL(fileURLWithPath: "/dev/null")
        } else {
            // Enable automatic lightweight migration
            storeDescription.shouldMigrateStoreAutomatically = true
            storeDescription.shouldInferMappingModelAutomatically = true
        }
    }
    
    private func setupViewContext() {
        // Configure main context for automatic merging
        container.viewContext.automaticallyMergesChangesFromParent = true
        container.viewContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
    }
    
    private func setupNotificationObservers() {
        // Set up notification observer to merge changes from background contexts
        NotificationCenter.default.addObserver(
            forName: .NSManagedObjectContextDidSave,
            object: nil,
            queue: .main
        ) { [weak container] notification in
            guard let container = container,
                  let context = notification.object as? NSManagedObjectContext,
                  context.persistentStoreCoordinator == container.viewContext.persistentStoreCoordinator else {
                return
            }
            
            if context == container.viewContext {
                // Main context saved - no need to force refresh on all background contexts
            } else {
                // Background context saved - merge changes into main context
                container.viewContext.mergeChanges(fromContextDidSave: notification)
            }
        }
    }
    
    private func loadPersistentStoreWithTimeout() {
        // Use a timeout to prevent Core Data from hanging indefinitely
        let timeout: TimeInterval = Constants.storeLoadTimeout
        let startTime = Date()
        
        Task {
            do {
                // Use Task.withTimeout for cleaner async timeout handling
                try await withThrowingTaskGroup(of: Void.self) { group in
                    group.addTask {
                        await self.loadPersistentStoreWithErrorHandling()
                    }
                    
                    group.addTask {
                        try await Task.sleep(nanoseconds: UInt64(timeout * 1_000_000_000))
                        throw TimeoutError()
                    }
                    
                    // Wait for either completion or timeout
                    try await group.next()
                    group.cancelAll()
                }
                let elapsedTime = Date().timeIntervalSince(startTime)
                Logger.coreData("Core Data loaded successfully in \(String(format: "%.2f", elapsedTime)) seconds", level: .info)
            } catch is TimeoutError {
                let elapsedTime = Date().timeIntervalSince(startTime)
                Logger.coreData("Core Data loading timed out after \(String(format: "%.2f", elapsedTime)) seconds, using fallback. The database may be large or experiencing I/O issues.", level: .warning)
                await MainActor.run {
                    self.fallbackToInMemoryStore()
                }
            } catch {
                let elapsedTime = Date().timeIntervalSince(startTime)
                Logger.coreData("Core Data loading failed after \(String(format: "%.2f", elapsedTime)) seconds: \(error.localizedDescription)", level: .warning)
                await MainActor.run {
                    self.fallbackToInMemoryStore()
                }
            }
            
            // Create preset teams and athletes if they don't exist (asynchronously to avoid blocking startup)
            try? await Task.sleep(nanoseconds: Constants.presetDataDelay)
            await Task.detached(priority: .utility) {
                Self.createPresetDataIfNeeded(in: self.container)
            }.value
        }
    }
    
    private struct TimeoutError: Error {}
    
    private func loadPersistentStoreWithErrorHandling() async {
        await withCheckedContinuation { continuation in
            container.loadPersistentStores { storeDescription, error in
                if let error = error as NSError? {
                    // Core Data error: \(error), \(error.userInfo)
                    
                    // Check if this is a migration error
                    if error.code == 134_110 { // Migration error
                        // Migration error detected! Attempting to recover by resetting database
                        // Delete the database files and try again
                        if self.resetDatabaseFiles(storeDescription: storeDescription) {
                            // Database files reset successfully. Reloading
                            // Try loading again after reset
                            self.container.loadPersistentStores { _, newError in
                                if let newError = newError {
                                    // Failed to recreate database after reset: \(newError)
                                    NotificationCenter.default.post(name: PersistenceController.storeFailureNotification, object: nil, userInfo: [
                                        "reason": "migration_recovery_failed",
                                        "error": newError.localizedDescription,
                                    ])
                                    self.fallbackToInMemoryStore()
                                } else {
                                    Logger.coreData("Successfully recreated Core Data database!", level: .info)
                                }
                                continuation.resume()
                            }
                        } else {
                            NotificationCenter.default.post(name: PersistenceController.storeFailureNotification, object: nil, userInfo: [
                                "reason": "reset_failed",
                                "error": "Could not reset database files for migration recovery",
                            ])
                            self.fallbackToInMemoryStore()
                            continuation.resume()
                        }
                    } else {
                        // For other errors, still fatal error in development
                        // Fatal Core Data error: \(error)
                        NotificationCenter.default.post(name: PersistenceController.storeFailureNotification, object: nil, userInfo: [
                            "reason": "load_failed",
                            "error": error.localizedDescription,
                        ])
                        self.fallbackToInMemoryStore()
                        continuation.resume()
                    }
                } else {
                    continuation.resume()
                }
            }
        }
    }
    
    /// Attempt to switch to an in-memory store so the app remains usable
    private func fallbackToInMemoryStore() {
        // Falling back to in-memory Core Data store
        let description = NSPersistentStoreDescription()
        description.type = NSInMemoryStoreType
        container.persistentStoreDescriptions = [description]
        container.loadPersistentStores { _, error in
            if let error = error {
                // Failed to load in-memory store: \(error)
                NotificationCenter.default.post(name: PersistenceController.storeFailureNotification, object: nil, userInfo: [
                    "reason": "in_memory_failed",
                    "error": error.localizedDescription,
                ])
            } else {
                // In-memory Core Data store loaded
            }
        }
    }

    private func resetDatabaseFiles(storeDescription: NSPersistentStoreDescription) -> Bool {
        guard let storeURL = storeDescription.url else {
            // No store URL found for migration error handling
            return false
        }
        
        // Deleting database files at: \(storeURL)
        let fileManager = FileManager.default
        
        do {
            // Remove main database file
            if fileManager.fileExists(atPath: storeURL.path) {
                try fileManager.removeItem(at: storeURL)
                // Deleted main database file
            }
            
            // Remove WAL file (Write Ahead Logging)
            let walURL = storeURL.appendingPathExtension("wal")
            if fileManager.fileExists(atPath: walURL.path) {
                try fileManager.removeItem(at: walURL)
                // Deleted WAL file
            }
            
            // Remove SHM file (Shared Memory)
            let shmURL = storeURL.appendingPathExtension("shm")
            if fileManager.fileExists(atPath: shmURL.path) {
                try fileManager.removeItem(at: shmURL)
                // Deleted SHM file
            }
            
            return true
        } catch {
            // Failed to delete database files: \(error)
            return false
        }
    }
    
    private static func createPresetDataIfNeeded(in container: NSPersistentContainer) {
        // CRITICAL: Never create preset data during tests
        guard !TestConfig.kIsRunningTests else {
            Logger.test("Skipping preset data creation during tests")
            return
        }
        
        // Use a background context to avoid blocking the main thread
        let backgroundContext = container.newBackgroundContext()
        
        backgroundContext.perform {
            // Check if teams already exist with optimized query
            let teamRequest = NSFetchRequest<NSManagedObject>(entityName: "Team")
            teamRequest.fetchLimit = 1 // Only need to check if any exist
            teamRequest.resultType = .countResultType // More efficient count query
            
            do {
                let existingTeamsCount = try backgroundContext.count(for: teamRequest)
                if existingTeamsCount > 0 {
                    // Teams already exist, skipping preset data creation
                    return
                }
            } catch {
                // Error checking for existing teams: \(error)
                return
            }
        
            // No existing teams found, creating preset data
            
            // Create preset teams and athletes
        let presetTeams = [
            ("Chaos 25/26", [
                "Banker, Jackson", "Battenfield, Kaylee", "Bernstein, Ashlyn", "Burke, Joee", "Cain, Rianna",
                "Chao, Dylan", "Chargualaf, Aubrey", "Chargualaf, Michaela", "Cook, Delaney", "Costa, Lacey",
                "Dennis, Jazmyn", "Dusseault, Sophia", "Haflich, Kailee", "Hawks, Khloe", "Jackson, Miles",
                "Johnson, Nicole", "Koehn, Jack", "Lafreniere, Hailey", "Lyson, Rylee", "Mann, Brennan",
                "Marinics, Scout", "Melonas, Mikenna", "Noble, Eden", "Popp, Axel", "Poppert, Paisley",
                "Scott, Ryder", "Toci, Charlotte", "Wendt, Brooklynn", "Wheelington, Sean",
            ]),
            ("Craze 25/26", [
                "Adams, Bailey", "Banville, Angel", "Berry, Madelynn", "Bond, Nadia", "Brandt, Bella",
                "Brandt, Brielle", "Busalacchi, Gabriella", "Carranza, Madelyn", "Castro, Jocelyn", "Cisneros, Selena",
                "Cloutier, Kim", "Dunsford, Kallie", "Kelley, Denali Skeigh", "Knopov, Abby", "Ko, Kensie",
                "Luangvisteh, Joanna", "Lyon, Zoey", "Malaab, Lily", "Martinez, Kalea", "Martinez, Mia",
                "Mauzy, Hadley", "Mauzy, Harper", "Micelli-Price, Savanna", "Paden, Lena", "Quirke, Caitlin",
                "Rodriguez, Olivia", "Shubert, Josie", "Spaulding, Talia", "Stitt, Fayelle", "Vaughn, Lauren",
            ]),
            ("Ferocity 25/26", [
                "Alexander, Angelea", "Arredondo, Annie", "Borjeson, Arlington", "Brown, Skylar", "Clifton, Ava",
                "Edwards, Emery", "Ely, Rose", "George, Myleigh", "Grijalva, Jasmine", "Grillos, Alexis",
                "Harvey, Savannah", "Hostetler, Raelynn", "Jackson, Neveah", "Kittle, Layla", "Kramer, Eden",
                "Krewson, Tabitha", "McAvene, Presley", "Pollett, Kayla", "Redhead, Reona", "Roberts, Kylie",
                "Rookus, Torrey", "Sanders, Amani", "Santana, Maya", "Sewell, Bella", "Swanson, Raelynn",
                "Ulloa, Alaynah", "Williams, Ja'Leyah",
            ]),
            ("Frenzy 25/26", [
                "Bennett, Kensie", "Burns, Lily", "Deer, Zoe", "Duke, Kennedy", "Fortuna, Melody",
                "Gillespie, Paisley", "Hernandez, Savannah", "Hollister, Sofia", "Jones, Desirey", "Jones, Katelyn",
                "Kidwell, Kaitlyn", "Kilgore, Vanessa", "Krushensky, Ella", "Lopez, Tessa", "McDuffee, Jillian",
                "Poulin, Madeline", "Quiazon, London", "Renteria, Melinda", "Rivera, Yelena", "Sewell, Alyssa",
                "Skipper, Anaaya", "Taggart, Ella", "Torres, Bibiana", "Zarate, Serenity",
            ]),
            ("Gossip 25/26", [
                "Boisvert, Alexis", "Bosch, Julia", "Burke, Joee", "Campillo, Alyx", "Carnley, Isabelle",
                "Clemons, Khloe", "Costa, Lacey", "Deal, Brielle", "Dunn, Reese", "Dusseault, Sophia",
                "Epperson, Annabelle", "Hawks, Khloe", "Herrera, Sophia", "Kent, Kaila", "Kuy, Everly",
                "Lebeck, Ainsley", "Ligon, Mikayla", "Lovering, Jennaca", "Morrin, Lily", "Penfold, Ava",
                "Poppert, Paisley", "Rivera, Tiana", "Rodriguez, Mia", "Shetler, Presley", "Talia, Chloe",
                "Tamisiea, Chloe", "Thomas, Mya", "Wendt, Brooklynn", "Wilson, Lillian",
            ]),
            ("Havoc 25/26", [
                "Anderson, Kamdyn", "Berry, Zoey", "Borjeson, Arlington", "Brandt, Brielle", "Carranza, Aubree",
                "de Jong, Aria", "Eisenman, Kenzie", "Ely, Rose", "Garcia, Avery", "Goodrich, Brooklyn",
                "Grant, Riyah", "Habib, Mila", "Hubbard, Odyssey", "Kelley, Lucy", "Kozak, Quinn",
                "Lane, Hailey", "Lavers, Aspen", "Leatherman, Harper", "Martindell, Emily", "McPherson, Nia",
                "Moore, Kaylin", "Nystrom, Zoey", "Pascucci, Mila", "Ross-Tait, Phoenix", "Shubert, Josie",
                "Smith, Madilyn", "Thomas, Everlee", "Thompson, Taylor", "Uribe, River", "Vargas, Laila",
            ]),
            ("Mutiny 25/26", [
                "Banker, Jasmine", "Carranza, Sadie", "Cox, Paiton", "Garcin, Eloise", "Knight, Alana",
                "Krewson, Kori", "Masters, Alana", "Reyes, Annaliz", "Scott, Kaia", "Teachout, Leila",
                "Viramontes-Marron, Victoria", "Vo, Adalynn",
            ]),
            ("Rebellion 25/26", [
                "Brown, Sekai", "Carrillo, Kataleya", "Castillejos, Valentina", "Cox, Paiton", "Escalante, Alexis \"Lexi\"",
                "Flannery, Brynn", "Gamboa-Anzar, Valentina", "Grant, Riyah", "Hiney, Cora", "Knight, Alana",
                "Lee, Cecilia", "Martin, Lily", "Morrow, Madison", "Pardue, Haley", "Pintor, Lailani",
                "Pollard, Kassidy", "Roberts, Sophie", "Salmond, Alexis", "Teachout, Leila", "Uribe, River",
                "Villa, Gabriella", "Vo, Adalynn",
            ]),
            ("Rogue 25/26", [
                "Andrade, Violet", "Arce, Janel", "Becker, Natalie", "Carrillo, Alina", "Dixon, Kara",
                "Dunn, Reese", "Enriquez, Aaliyah", "Ferrin, Kylieann", "Figueroa, Ariana", "Garcia, Jordan",
                "Gullberg, Pearl", "Izaguirre, Adrianna", "Jones, Mackenzie", "Mann, Brennan", "McKittrick, Caylee",
                "Melonas, Mikenna", "Mills, Alexis", "Moffat, Bella", "Moore, Laney", "Popp, Axel",
                "Poukkula, America", "Provenzano, Giada", "Provenzano, Silvana", "Rammelsberg, Hayden", "Scott, Ryder",
                "Smith, Elliot", "Storms, Carson", "Thomas, Leana", "Torres, Layla", "Triplett, Madelyn",
                "Wheelington, Sean", "Young, Reese",
            ]),
            ("Senior Smack 25/26", [
                "Allen, Olivia", "Azhocar, Chloe", "Barker, Kylie", "Carter-Dyresen, Violet", "Cason, Karoline",
                "Davis, Sadie", "Edwards, Rachel", "Gomez, Alex", "Grunstad, Madison", "Kennard, Bryn",
                "Khouri, Mia", "Kozak, Quinn", "Lavers, Aspen", "Leach, Jordan", "Leon, Sofia",
                "Lomas, Bailey", "Mason Schmidt, Katalina", "Pascucci, Avery", "Rodriguez, Ariel", "Rodriguez, Aubrey",
                "Santana, Isabella", "Simmons, Savannah", "Slatinsky, Harper", "Smith, Madilyn", "Yanez, Alli",
                "Young, Phoebe",
            ]),
            ("Venom 25/26", [
                "Arnaudy, Elodie", "Battenfield, Kaylee", "Brakenbury, Anika", "Clagett, Riley", "Deleon, Jaidyn",
                "Diaz, Maya", "Grant, Tatum", "Hendry, Jarrett", "Hendry, Mackayla", "Holmes, Hailey",
                "Jackson, Miles", "Noble, Eden", "Penfold, Ella", "Remaly, Kailani", "Samuel, Miya",
                "Scharf, Addison", "Wheelington, Taylor",
            ]),
        ]
        
            for (teamName, athleteNames) in presetTeams {
                guard let teamEntity = NSEntityDescription.entity(forEntityName: "Team", in: backgroundContext) else {
                    fatalError("Failed to find Team entity description in background context.")
                }
                let team = NSManagedObject(entity: teamEntity, insertInto: backgroundContext)
                team.setValue(UUID(), forKey: "id")
                team.setValue(teamName, forKey: "name")
                team.setValue(Date(), forKey: "createdDate")
                team.setValue(1, forKey: "level")
                
                for athleteName in athleteNames {
                    guard let athleteEntity = NSEntityDescription.entity(forEntityName: "Athlete", in: backgroundContext) else {
                        fatalError("Failed to find Athlete entity description in background context.")
                    }
                    let athlete = NSManagedObject(entity: athleteEntity, insertInto: backgroundContext)
                    athlete.setValue(UUID(), forKey: "id")
                    athlete.setValue(athleteName, forKey: "name")
                    athlete.setValue(team, forKey: "team")
                }
            }
            
            do {
                try backgroundContext.save()
                // Drop cached objects to minimize memory after seeding
                backgroundContext.reset()
                // Preset teams and athletes created successfully
            } catch {
                // Error creating preset data: \(error)
            }
        }
    }
}
