//
//  Persistence.swift
//  CheerCenter
//
//  Created by Ian Richardson on 9/5/25.
//

import CoreData
import Foundation
import os.signpost

extension Notification.Name {
    static let dataSeedingProgress = Notification.Name("dataSeedingProgress")
}

class PersistenceController {
    // MARK: - Constants
    
    private enum Constants {
        static let storeLoadTimeout: TimeInterval = 30.0 // 30 second timeout (increased to handle large databases)
        static let presetDataDelay: UInt64 = 1_000_000_000 // 1 second delay in nanoseconds
    }
    
    // Instruments profiling support
    private static let signpostLog = OSLog(subsystem: "com.cheercenter.persistence", category: .pointsOfInterest)
    /// Backing store for the shared persistence controller instance.
    /// Allows the app to bootstrap Core Data off the main thread and reuse the
    /// same container everywhere without incurring duplicate initialization work.
    private static var sharedInstance: PersistenceController?
    private static let sharedQueue = DispatchQueue(label: "com.cheercenter.persistence.shared")
    
    /// Lazy shared instance that only initializes when accessed.
    /// During tests, this should NOT be accessed to prevent Core Data conflicts.
    static var shared: PersistenceController {
        sharedQueue.sync {
            if let existing = sharedInstance {
                return existing
            }
            
            guard !TestConfig.kIsRunningTests else {
                fatalError(Self.testAccessFatalMessage)
            }
            
            let controller = PersistenceController()
            sharedInstance = controller
            return controller
        }
    }
    
    /// Allows the application to explicitly provide the shared instance once Core Data
    /// has been initialized on a background queue.
    /// - Parameter controller: The persistence controller to reuse globally.
    static func configureSharedInstance(_ controller: PersistenceController) {
        sharedQueue.sync {
            sharedInstance = controller
        }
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
    // Store completion handler to keep self alive during async store loading
    private var initializationCompletion: ((PersistenceController) -> Void)?
    
    private static let testAccessFatalMessage = """
        Use SharedTestCoreDataStack instead in your tests.
        """
    
    init(inMemory: Bool = false, skipInitialization: Bool = false, completion: ((PersistenceController) -> Void)? = nil) {
        Logger.coreData("PersistenceController.init starting (inMemory: \(inMemory), skipInitialization: \(skipInitialization))", level: .info)
        container = NSPersistentContainer(name: "CheerCenter")
        
        // Store completion handler to keep self alive during async operations
        self.initializationCompletion = completion
        
        guard !skipInitialization else {
            Logger.coreData("Skipping initialization as requested", level: .info)
            if let completion = completion {
                completion(self)
            }
            self.initializationCompletion = nil
            return
        }
        
        if inMemory {
            Logger.coreData("Configuring in-memory store", level: .info)
            container.persistentStoreDescriptions.first!.url = URL(fileURLWithPath: "/dev/null")
            container.persistentStoreDescriptions.first!.type = NSInMemoryStoreType
        } else {
            // Configure store description for disk-based store
            if let description = container.persistentStoreDescriptions.first {
                description.shouldMigrateStoreAutomatically = true
                description.shouldInferMappingModelAutomatically = true
                Logger.coreData("Configured disk-based store with automatic migration", level: .info)
            }
        }
        
        Logger.coreData("Calling loadPersistentStore...", level: .info)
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
    
    private func loadPersistentStore(completion: ((PersistenceController) -> Void)? = nil) {
        os_signpost(.begin, log: Self.signpostLog, name: "Load Persistent Store")
        Logger.coreData("Starting to load persistent store...", level: .info)
        
        let description = container.persistentStoreDescriptions.first
        // Use async loading now that WAL/SHM cleanup is working
        description?.shouldAddStoreAsynchronously = true
        
        // Log store location for debugging and check for corruption
        if let storeURL = description?.url {
            Logger.coreData("Store URL: \(storeURL.path)", level: .info)
            let fileManager = FileManager.default
            
            // Check for existing store files
            let sqliteFile = storeURL.path
            let walFile = sqliteFile + "-wal"
            let shmFile = sqliteFile + "-shm"
            
            if fileManager.fileExists(atPath: sqliteFile) {
                do {
                    let attributes = try fileManager.attributesOfItem(atPath: sqliteFile)
                    let fileSize = attributes[.size] as? Int64 ?? 0
                    Logger.coreData("Store file exists. Size: \(fileSize) bytes", level: .info)
                    
                    // Check for WAL/SHM files (can cause hangs if corrupted)
                    var hasWalOrShm = false
                    if fileManager.fileExists(atPath: walFile) {
                        Logger.coreData("WAL file exists: \(walFile)", level: .info)
                        hasWalOrShm = true
                    }
                    if fileManager.fileExists(atPath: shmFile) {
                        Logger.coreData("SHM file exists: \(shmFile)", level: .info)
                        hasWalOrShm = true
                    }
                    
                    // If file is suspiciously small or zero, it might be corrupted
                    if fileSize == 0 {
                        Logger.coreData("WARNING: Store file is 0 bytes - deleting corrupted files!", level: .warning)
                        try Self.deleteStoreFiles(at: storeURL)
                    } else if hasWalOrShm {
                        // WAL/SHM files can cause hangs if the database wasn't properly closed
                        // Try to delete them to force a clean state
                        Logger.coreData("WARNING: WAL/SHM files detected. These can cause hangs. Deleting...", level: .warning)
                        try Self.deleteWALAndSHMFiles(at: storeURL)
                    }
                } catch {
                    Logger.coreData("Store file exists but couldn't read size: \(error.localizedDescription)", level: .warning)
                    // Try to delete corrupted files
                    do {
                        try Self.deleteStoreFiles(at: storeURL)
                        Logger.coreData("Deleted potentially corrupted store files", level: .info)
                    } catch {
                        Logger.coreData("Failed to delete store files: \(error.localizedDescription)", level: .error)
                    }
                }
            } else {
                Logger.coreData("Store file does not exist (will be created)", level: .info)
            }
        }
        
        Logger.coreData("Calling loadPersistentStores (async)...", level: .info)
        let loadStartTime = Date()
        
        // Capture self strongly - the PersistenceController must stay alive until store loading completes
        // The caller (CheerCenterApp) keeps a reference to ensure this
        container.loadPersistentStores { [self] _, error in
            
            let loadDuration = Date().timeIntervalSince(loadStartTime)
            Logger.coreData("loadPersistentStores completion handler called after \(String(format: "%.2f", loadDuration)) seconds", level: .info)

            if let error = error as NSError? {
                Logger.coreData("ERROR: Store load failed: \(error.localizedDescription)", level: .error)
                Logger.coreData("ERROR DETAILS: \(error)", level: .error)
                os_signpost(.end, log: Self.signpostLog, name: "Load Persistent Store")
                self.handleLoadError(error)
                completion?(self)
                // Clear completion handler to allow deallocation after initialization
                self.initializationCompletion = nil
                return
            }

            Logger.coreData("Store loaded successfully. Configuring view context...", level: .info)
            self.container.viewContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
            self.container.viewContext.automaticallyMergesChangesFromParent = true

            Logger.coreData("Starting data seeding check...", level: .info)
            os_signpost(.end, log: Self.signpostLog, name: "Load Persistent Store")
            
            // Quick synchronous check on main context first (much faster)
            os_signpost(.begin, log: Self.signpostLog, name: "Data Seeding Check")
            let needsSeeding = self.checkIfSeedingNeeded()
            os_signpost(.end, log: Self.signpostLog, name: "Data Seeding Check")
            
            if needsSeeding {
                // Only create background context if we actually need to seed
                self.seedDataIfNeeded {
                    Logger.coreData("Data seeding completed. Calling final completion handler...", level: .info)
                    DispatchQueue.main.async {
                        completion?(self)
                        // Clear completion handler to allow deallocation after initialization
                        self.initializationCompletion = nil
                    }
                }
            } else {
                Logger.coreData("Data seeding check complete (no seeding needed). Calling completion handler...", level: .info)
                DispatchQueue.main.async {
                    completion?(self)
                    // Clear completion handler to allow deallocation after initialization
                    self.initializationCompletion = nil
                }
            }
        }
        
        Logger.coreData("loadPersistentStores call returned (async operation started)", level: .info)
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
    
    /// Quick synchronous check on main context to see if seeding is needed
    /// Returns true if no teams exist, false otherwise
    private func checkIfSeedingNeeded() -> Bool {
        guard !didSeedData else {
            Logger.coreData("Already seeded, skipping check", level: .info)
            return false
        }
        
        let fetchRequest: NSFetchRequest<Team> = Team.fetchRequest()
        fetchRequest.fetchLimit = 1
        fetchRequest.resultType = .countResultType
        
        do {
            let count = try container.viewContext.count(for: fetchRequest)
            Logger.coreData("Quick check: Found \(count) existing teams", level: .info)
            return count == 0
        } catch {
            Logger.coreData("Quick check failed: \(error.localizedDescription). Will attempt background check.", level: .warning)
            // If quick check fails, return true to trigger full background check
            return true
        }
    }
    
    private func seedDataIfNeeded(completion: @escaping () -> Void) {
        // Note: We've already checked if seeding is needed, so we can skip the check here
        guard !didSeedData else {
            Logger.coreData("Already seeded, skipping", level: .info)
            completion()
            return
        }
        
        let backgroundContext = container.newBackgroundContext()
        // Configure context for optimal performance during seeding
        backgroundContext.undoManager = nil // Don't need undo for seeding
        backgroundContext.perform { [weak self] in
            guard let self = self, !self.didSeedData else {
                completion()
                return
            }
            
            Logger.coreData("Starting data seeding on background context...", level: .info)
            os_signpost(.begin, log: Self.signpostLog, name: "Data Seeding")
            
            do {
                let startTime = Date()
                try Self.createPresetData(in: backgroundContext)
                let createTime = Date().timeIntervalSince(startTime)
                Logger.coreData("Created preset data in \(String(format: "%.2f", createTime)) seconds.", level: .info)
                
                os_signpost(.end, log: Self.signpostLog, name: "Data Seeding")
                self.didSeedData = true
                Logger.coreData("Data seeding completed successfully.", level: .info)
            } catch {
                Logger.coreData("ERROR: Data seeding failed: \(error.localizedDescription)", level: .error)
                Logger.coreData("ERROR DETAILS: \(error)", level: .error)
                os_signpost(.end, log: Self.signpostLog, name: "Data Seeding")
                // Still mark as seeded to prevent retry loops
                self.didSeedData = true
            }
            
            Logger.coreData("Calling completion handler...", level: .info)
            completion()
            Logger.coreData("Completion handler called.", level: .info)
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
    
    /// Deletes all Core Data store files (main file, WAL, and SHM)
    static func deleteStoreFiles(at storeURL: URL) throws {
        let fileManager = FileManager.default
        
        // Delete main database file
        if fileManager.fileExists(atPath: storeURL.path) {
            try fileManager.removeItem(at: storeURL)
            Logger.coreData("Deleted main database file: \(storeURL.path)", level: .info)
        }
        
        // Delete WAL and SHM files
        try deleteWALAndSHMFiles(at: storeURL)
    }
    
    /// Deletes WAL and SHM files (can cause hangs if database wasn't properly closed)
    static func deleteWALAndSHMFiles(at storeURL: URL) throws {
        let fileManager = FileManager.default
        
        // Remove WAL file (Write Ahead Logging)
        let walURL = storeURL.appendingPathExtension("wal")
        if fileManager.fileExists(atPath: walURL.path) {
            try fileManager.removeItem(at: walURL)
            Logger.coreData("Deleted WAL file: \(walURL.path)", level: .info)
        }
        
        // Remove SHM file (Shared Memory)
        let shmURL = storeURL.appendingPathExtension("shm")
        if fileManager.fileExists(atPath: shmURL.path) {
            try fileManager.removeItem(at: shmURL)
            Logger.coreData("Deleted SHM file: \(shmURL.path)", level: .info)
        }
    }
    
    /// Creates a sample team with athletes for initial app launch
    static func createPresetData(in context: NSManagedObjectContext) throws {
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
            Logger.coreData("Saving \(totalTeams) teams with athletes...", level: .info)
            try context.save()
            // Drop cached objects to minimize memory after seeding
            context.reset()
            Logger.coreData("Preset teams and athletes created successfully.", level: .info)
        } catch {
            Logger.coreData("ERROR: Failed to save preset data: \(error.localizedDescription)", level: .error)
            Logger.coreData("ERROR DETAILS: \(error)", level: .error)
            // Re-throw so the caller knows about the failure
            throw error
        }
    }
}
