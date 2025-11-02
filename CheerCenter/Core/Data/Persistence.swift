//
//  Persistence.swift
//  CheerCenter
//
//  Created by Ian Richardson on 9/5/25.
//

import CoreData
import Foundation

extension Notification.Name {
    static let dataSeedingProgress = Notification.Name("dataSeedingProgress")
}

class PersistenceController {
    // MARK: - Constants
    
    private enum Constants {
        static let storeLoadTimeout: TimeInterval = 30.0 // 30 second timeout (increased to handle large databases)
        static let presetDataDelay: UInt64 = 1_000_000_000 // 1 second delay in nanoseconds
    }
    /// Backing store for the shared persistence controller instance.
    /// Allows the app to bootstrap Core Data off the main thread and reuse the
    /// same container everywhere without incurring duplicate initialization work.
    private static var sharedInstance: PersistenceController?
    
    /// Lazy shared instance that only initializes when accessed.
    /// During tests, this should NOT be accessed to prevent Core Data conflicts.
    static var shared: PersistenceController {
        guard !TestConfig.kIsRunningTests else {
            fatalError(Self.testAccessFatalMessage)
        }
        
        if let existing = sharedInstance {
            return existing
        }
        
        let controller = PersistenceController()
        sharedInstance = controller
        return controller
    }
    
    /// Allows the application to explicitly provide the shared instance once Core Data
    /// has been initialized on a background queue.
    /// - Parameter controller: The persistence controller to reuse globally.
    static func configureSharedInstance(_ controller: PersistenceController) {
        sharedInstance = controller
    }
    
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
    private var didSeedData = false
    
    private static let testAccessFatalMessage = """
        PersistenceController.shared should never be accessed during tests.
        This causes Core Data model conflicts.
        Use SharedTestCoreDataStack instead in your tests.
        """
    
    init(inMemory: Bool = false, skipInitialization: Bool = false, completion: (() -> Void)? = nil) {
        container = NSPersistentContainer(name: "CheerCenter")
        
        guard !skipInitialization else {
            completion?()
            return
        }
        
        if inMemory {
            container.persistentStoreDescriptions.first!.url = URL(fileURLWithPath: "/dev/null")
            container.persistentStoreDescriptions.first!.type = NSInMemoryStoreType
        }
        
        loadPersistentStore(completion: completion)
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
    
    private func loadPersistentStore(completion: (() -> Void)? = nil) {
        let description = container.persistentStoreDescriptions.first
        description?.shouldAddStoreAsynchronously = true
        
        container.loadPersistentStores { [weak self] storeDescription, error in
            guard let self = self else { return }
            
            if let error = error as NSError? {
                self.handleLoadError(error)
                completion?()
                return
            }
            
            Logger.coreData("Core Data store loaded successfully.", level: .info)
            self.container.viewContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
            self.container.viewContext.automaticallyMergesChangesFromParent = true
            
            self.seedDataIfNeeded {
                DispatchQueue.main.async {
                    completion?()
                }
            }
        }
    }
    
    private func handleLoadError(_ error: NSError) {
        let errorMessage = "Unresolved error \(error), \(error.userInfo)"
        Logger.coreData(errorMessage, level: .error)
        
        #if DEBUG
        fatalError(errorMessage)
        #else
        // In production, you might want to log this to a remote service
        // and perhaps show a user-friendly error message.
        #endif
    }
    
    // MARK: - Data Seeding
    
    private func seedDataIfNeeded(completion: @escaping () -> Void) {
        let backgroundContext = container.newBackgroundContext()
        backgroundContext.perform { [weak self] in
            guard let self = self, !self.didSeedData else {
                completion()
                return
            }
            
            let fetchRequest: NSFetchRequest<Team> = Team.fetchRequest()
            fetchRequest.fetchLimit = 1
            
            do {
                let count = try backgroundContext.count(for: fetchRequest)
                if count == 0 {
                    Logger.coreData("No existing data found. Seeding preset data.", level: .info)
                    Self.createPresetData(in: backgroundContext)
                    try backgroundContext.save()
                    self.didSeedData = true
                } else {
                    Logger.coreData("Existing data found. Skipping data seeding.", level: .info)
                    self.didSeedData = true
                }
            } catch {
                Logger.coreData("Failed to check for or seed data: \(error.localizedDescription)", level: .error)
            }
            
            completion()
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
    
    /// Creates a sample team with athletes for initial app launch
    static func createPresetData(in context: NSManagedObjectContext) {
        // CRITICAL: Never create preset data during tests
        guard !TestConfig.kIsRunningTests else {
            Logger.coreData("Skipping preset data creation in test environment.", level: .debug)
            return
        }
        
        // This function now assumes it is being run on a background context.
        
        // Check if teams already exist with optimized query
        let teamRequest = NSFetchRequest<NSManagedObject>(entityName: "Team")
        teamRequest.fetchLimit = 1
        teamRequest.resultType = .countResultType
        
        do {
            let existingTeamsCount = try context.count(for: teamRequest)
            if existingTeamsCount > 0 {
                // Teams already exist, skipping preset data creation
                return
            }
        } catch {
            // Error checking for existing teams: \(error)
            return
        }
        
        // No existing teams found, creating preset data
        DispatchQueue.main.async {
            NotificationCenter.default.post(
                name: .dataSeedingProgress,
                object: nil,
                userInfo: [
                    "progress": 0.05,
                    "message": "Seeding database with sample teams...",
                    "stepName": "Data Seeding"
                ]
            )
        }
        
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
        
        let totalTeams = presetTeams.count
        for (index, (teamName, athleteNames)) in presetTeams.enumerated() {
            guard let teamEntity = NSEntityDescription.entity(forEntityName: "Team", in: context) else {
                fatalError("Failed to find Team entity description in background context.")
            }
            let team = NSManagedObject(entity: teamEntity, insertInto: context)
            team.setValue(UUID(), forKey: "id")
            team.setValue(teamName, forKey: "name")
            team.setValue(Date(), forKey: "createdDate")
            team.setValue(1, forKey: "level")
            
            for athleteName in athleteNames {
                guard let athleteEntity = NSEntityDescription.entity(forEntityName: "Athlete", in: context) else {
                    fatalError("Failed to find Athlete entity description in background context.")
                }
                let athlete = NSManagedObject(entity: athleteEntity, insertInto: context)
                athlete.setValue(UUID(), forKey: "id")
                athlete.setValue(athleteName, forKey: "name")
                athlete.setValue(team, forKey: "team")
            }
            
            let progress = 0.05 + (Double(index + 1) / Double(totalTeams)) * 0.75 // Progress from 0.05 to 0.8
            let message = "Creating team: \(teamName)"
            DispatchQueue.main.async {
                NotificationCenter.default.post(
                    name: .dataSeedingProgress,
                    object: nil,
                    userInfo: [
                        "progress": progress,
                        "message": message,
                        "stepName": "Data Seeding",
                        "details": "\(index + 1) of \(totalTeams)"
                    ]
                )
            }
        }
        
        do {
            try context.save()
            // Drop cached objects to minimize memory after seeding
            context.reset()
            // Preset teams and athletes created successfully
        } catch {
            // Error creating preset data: \(error)
        }
    }
}
