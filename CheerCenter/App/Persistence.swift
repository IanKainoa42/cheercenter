//
//  Persistence.swift
//  CheerCenter
//
//  Created by Ian Richardson on 9/5/25.
//

import CoreData
import Foundation
import UIKit
import os.log
import os.signpost

extension Notification.Name {
    public static let dataSeedingProgress = Notification.Name("dataSeedingProgress")
}

class PersistenceController {
    // MARK: - Constants

    private enum Constants {
        static let storeLoadTimeout: TimeInterval = 30.0  // 30 second timeout (increased to handle large databases)
        static let presetDataDelay: UInt64 = 1_000_000_000  // 1 second delay in nanoseconds
    }

    // Instruments profiling support
    private static let signpostLog = OSLog(
        subsystem: "com.cheercenter.persistence", category: .pointsOfInterest)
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

            if TestConfig.kIsRunningTests {
                AppLogger.coreData(Self.testAccessFatalMessage, level: .error)
                // Fallback to an in-memory controller for tests if this is hit, ensuring no crash
                let controller = PersistenceController(inMemory: true)
                sharedInstance = controller
                return controller
            }

            let controller = PersistenceController()
            sharedInstance = controller
            return controller
        }
    }

    // ... (keep configureSharedInstance and storeFailureNotification)

    @MainActor
    static let preview: PersistenceController = {
        let result = PersistenceController(inMemory: true)
        let viewContext = result.container.viewContext

        // Create sample teams and athletes for preview
        if let teamEntity = NSEntityDescription.entity(forEntityName: "Team", in: viewContext) {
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

            if let athleteEntity = NSEntityDescription.entity(
                forEntityName: "Athlete", in: viewContext)
            {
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
            } else {
                AppLogger.coreData(
                    "Failed to find Athlete entity description during preview generation.",
                    level: .error)
            }
        } else {
            AppLogger.coreData(
                "Failed to find Team entity description during preview generation.", level: .error)
        }

        do {
            try viewContext.save()
        } catch {
            let nsError = error as NSError
            AppLogger.coreData(
                "Preview context save failed: \(nsError) | info=\(nsError.userInfo)", level: .error)
        }
        return result
    }()

    // ...

    private func setupStoreDescription(inMemory: Bool) {
        if container.persistentStoreDescriptions.first == nil {
            AppLogger.coreData(
                "NSPersistentContainer is missing a store description. Creating default.",
                level: .warning)
            container.persistentStoreDescriptions = [NSPersistentStoreDescription()]
        }

        guard let storeDescription = container.persistentStoreDescriptions.first else {
            return  // Should not happen after check above
        }

        if inMemory {
            storeDescription.url = URL(fileURLWithPath: "/dev/null")
        } else {
            // Enable automatic lightweight migration
            storeDescription.shouldMigrateStoreAutomatically = true
            storeDescription.shouldInferMappingModelAutomatically = true
        }
    }

    // ...

    private func handleLoadError(_ error: NSError) {
        let errorMessage = "Unresolved error \(error), \(error.userInfo)"
        AppLogger.coreData(errorMessage, level: .error)

        #if DEBUG
            // Start with a non-fatal error to avoid crashing dev sessions immediately unless critical
            print("CRITICAL CORE DATA ERROR: \(errorMessage)")
        #else
            // In production, you might want to log this to a remote service
            // and perhaps show a user-friendly error message.
        #endif
    }

    let container: NSPersistentContainer
    private var currentDataSeeder: DataSeeder?
    // Store completion handler to keep self alive during async store loading.
    private var initializationCompletion: ((PersistenceController) -> Void)?

    private static let testAccessFatalMessage = """
        Use SharedTestCoreDataStack instead in your tests.
        """

    init(
        inMemory: Bool = false, skipInitialization: Bool = false,
        completion: ((PersistenceController) -> Void)? = nil
    ) {
        AppLogger.coreData(
            "PersistenceController.init starting (inMemory: \(inMemory), skipInitialization: \(skipInitialization))",
            level: .info)
        container = NSPersistentContainer(name: "CheerCenter")

        // Store completion handler to keep self alive during async operations
        self.initializationCompletion = completion

        guard !skipInitialization else {
            AppLogger.coreData("Skipping initialization as requested", level: .info)
            if let completion = completion {
                completion(self)
            }
            self.initializationCompletion = nil
            return
        }

        if inMemory {
            AppLogger.coreData("Configuring in-memory store", level: .info)
            if let description = container.persistentStoreDescriptions.first {
                description.url = URL(fileURLWithPath: "/dev/null")
                description.type = NSInMemoryStoreType
            }
        } else {
            // Configure store description for disk-based store
            if let description = container.persistentStoreDescriptions.first {
                description.shouldMigrateStoreAutomatically = true
                description.shouldInferMappingModelAutomatically = true
                AppLogger.coreData(
                    "Configured disk-based store with automatic migration", level: .info)
            }
        }

        AppLogger.coreData("Calling loadPersistentStore...", level: .info)
        loadPersistentStore(completion: completion)
    }

    // MARK: - Setup Methods

    private func setupSkipInitializationMode() {
        #if DEBUG
            AppLogger.test("PersistenceController: Skipping initialization (test mode)")
        #endif
        // Create an in-memory store description but don't load it
        let description = NSPersistentStoreDescription()
        description.type = NSInMemoryStoreType
        description.url = URL(fileURLWithPath: "/dev/null")
        container.persistentStoreDescriptions = [description]
        // Do NOT call loadPersistentStores - this prevents conflicts
    }

    private func setupStoreDescription(inMemory: Bool) {
        if container.persistentStoreDescriptions.first == nil {
            AppLogger.coreData(
                "NSPersistentContainer is missing a store description. Creating default.",
                level: .warning)
            container.persistentStoreDescriptions = [NSPersistentStoreDescription()]
        }

        guard let storeDescription = container.persistentStoreDescriptions.first else {
            return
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
                context.persistentStoreCoordinator
                    == container.viewContext.persistentStoreCoordinator
            else {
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
        AppLogger.coreData("Starting to load persistent store...", level: .info)

        let description = container.persistentStoreDescriptions.first
        // Use async loading now that WAL/SHM cleanup is working
        description?.shouldAddStoreAsynchronously = true

        // Log store location for debugging and check for corruption
        if let storeURL = description?.url {
            AppLogger.coreData("Store URL: \(storeURL.lastPathComponent)", level: .info)
            let fileManager = FileManager.default

            // Check for existing store files
            let sqliteFile = storeURL.path
            let walFile = sqliteFile + "-wal"
            let shmFile = sqliteFile + "-shm"

            if fileManager.fileExists(atPath: sqliteFile) {
                do {
                    let attributes = try fileManager.attributesOfItem(atPath: sqliteFile)
                    let fileSize = attributes[.size] as? Int64 ?? 0
                    AppLogger.coreData("Store file exists. Size: \(fileSize) bytes", level: .info)

                    // WAL/SHM files are part of Core Data's standard operation in WAL mode.
                    // Deleting them manually can lead to data loss.
                    // Core Data will handle recovery from these files automatically if needed.
                    if fileManager.fileExists(atPath: walFile) {
                        AppLogger.coreData("WAL file exists: \(walFile)", level: .info)
                    }
                    if fileManager.fileExists(atPath: shmFile) {
                        AppLogger.coreData("SHM file exists: \(shmFile)", level: .info)
                    }

                    // If file is suspiciously small or zero, it might be corrupted
                    if fileSize == 0 {
                        AppLogger.coreData(
                            "WARNING: Store file is 0 bytes - renaming potentially corrupted files.",
                            level: .warning)

                        // Instead of deleting, we rename them to preserve data in case of false positives
                        // or for later forensic analysis.
                        try Self.renameCorruptedStoreFiles(at: storeURL)
                    }
                } catch {
                    AppLogger.coreData(
                        "Store file exists but couldn't read size: \(error.localizedDescription)",
                        level: .warning)
                    // Try to rename corrupted files
                    do {
                        try Self.renameCorruptedStoreFiles(at: storeURL)
                        AppLogger.coreData(
                            "Renamed potentially corrupted store files", level: .info)
                    } catch {
                        AppLogger.coreData(
                            "Failed to rename store files: \(error.localizedDescription)",
                            level: .error)
                    }
                }
            } else {
                AppLogger.coreData("Store file does not exist (will be created)", level: .info)
            }
        }

        AppLogger.coreData("Calling loadPersistentStores (async)...", level: .info)
        let loadStartTime = Date()

        // Begin background task to prevent termination during store load/migration
        var bgTask: UIBackgroundTaskIdentifier = .invalid
        bgTask = UIApplication.shared.beginBackgroundTask(withName: "CoreDataStoreLoad") {
            // Expiration handler
            AppLogger.coreData("CoreDataStoreLoad background task expired!", level: .error)
            UIApplication.shared.endBackgroundTask(bgTask)
            bgTask = .invalid
        }

        container.loadPersistentStores { [self] _, error in
            // End background task when complete
            if bgTask != .invalid {
                UIApplication.shared.endBackgroundTask(bgTask)
                bgTask = .invalid
            }

            let loadDuration = Date().timeIntervalSince(loadStartTime)
            AppLogger.coreData(
                "loadPersistentStores completion handler called after \(String(format: "%.2f", loadDuration)) seconds",
                level: .info)

            if let error = error as NSError? {
                AppLogger.coreData(
                    "ERROR: Store load failed: \(error.localizedDescription)", level: .error)
                AppLogger.coreData("ERROR DETAILS: \(error)", level: .error)
                os_signpost(.end, log: Self.signpostLog, name: "Load Persistent Store")
                self.handleLoadError(error)
                completion?(self)
                // Clear completion handler to allow deallocation after initialization
                self.initializationCompletion = nil
                return
            }

            AppLogger.coreData(
                "Store loaded successfully. Configuring view context...", level: .info)
            self.container.viewContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
            self.container.viewContext.automaticallyMergesChangesFromParent = true

            AppLogger.coreData("Starting data seeding check...", level: .info)
            os_signpost(.end, log: Self.signpostLog, name: "Load Persistent Store")

            // Delegate seeding to DataSeeder
            let dataSeeder = DataSeeder(container: self.container)
            self.currentDataSeeder = dataSeeder

            dataSeeder.seedDataIfNeeded {
                AppLogger.coreData(
                    "Data seeding check/execution complete. Calling completion handler...",
                    level: .info)
                Task { @MainActor in
                    completion?(self)
                    // Clear completion handler to allow deallocation after initialization
                    self.initializationCompletion = nil
                    // Release seeder
                    self.currentDataSeeder = nil
                }
            }
        }

        AppLogger.coreData(
            "loadPersistentStores call returned (async operation started)", level: .info)
    }

    private func handleLoadError(_ error: NSError) {
        let errorMessage = "Unresolved error \(error), \(error.userInfo)"
        AppLogger.coreData(errorMessage, level: .error)

        #if DEBUG
            print("CRITICAL CORE DATA ERROR: \(errorMessage)")
        #else
            // In production, you might want to log this to a remote service
            // and perhaps show a user-friendly error message.
        #endif
    }

    /// Renames store files at the given URL to .corrupted extension
    private static func renameCorruptedStoreFiles(at storeURL: URL) throws {
        let fileManager = FileManager.default
        let timestamp = Int(Date().timeIntervalSince1970)

        let files = [
            storeURL,
            storeURL.appendingPathExtension("wal"),
            storeURL.appendingPathExtension("shm"),
        ]

        for file in files {
            if fileManager.fileExists(atPath: file.path) {
                let newURL = file.appendingPathExtension("corrupted.\(timestamp)")
                try fileManager.moveItem(at: file, to: newURL)
                AppLogger.coreData(
                    "Moved corrupted file \(file.lastPathComponent) to \(newURL.lastPathComponent)",
                    level: .info)
            }
        }
    }

    // MARK: - Data Seeding

    // Seeding logic has been moved to DataSeeder class below
}

// MARK: - Data Seeding Components
// Moved here to ensure compilation visibility without modifying project file structure

/// Responsible for seeding the Core Data store with initial data.
final class DataSeeder {
    // MARK: - Properties

    private let container: NSPersistentContainer
    private static let signpostLog = OSLog(
        subsystem: "com.cheercenter.persistence", category: .pointsOfInterest)
    private var didSeedData = false

    // UserDefaults key for tracking seeding completion
    private static let seedingCompletedKey = "DataSeederCompletedInitialSeeding"

    // MARK: - Initialization

    init(container: NSPersistentContainer) {
        self.container = container
    }

    // MARK: - Public API

    /// Checks if seeding is needed and performs it if necessary.
    /// - Parameter completion: Called when seeding is complete or skipped.
    func seedDataIfNeeded(completion: @escaping () -> Void) {
        // Perform check on background context to avoid blocking main thread
        let backgroundContext = container.newBackgroundContext()
        backgroundContext.perform { [weak self] in
            guard let self = self else { return }

            if !self.checkIfSeedingNeeded(in: backgroundContext) {
                AppLogger.coreData("Data seeding check complete (no seeding needed).", level: .info)
                Task { @MainActor in
                    completion()
                }
                return
            }

            self.performSeeding(completion: completion)
        }
    }

    // MARK: - Private Methods

    /// Check if seeding is needed using the provided context
    /// Returns true if no teams exist, false otherwise
    private func checkIfSeedingNeeded(in context: NSManagedObjectContext) -> Bool {
        guard !didSeedData else {
            AppLogger.coreData("Already seeded this session, skipping check", level: .info)
            return false
        }

        // Fast path: Check UserDefaults first to avoid Core Data query
        if UserDefaults.standard.bool(forKey: Self.seedingCompletedKey) {
            AppLogger.coreData(
                "Seeding completed in previous session (cached), skipping check", level: .info)
            return false
        }

        let fetchRequest: NSFetchRequest<Team> = Team.fetchRequest()
        fetchRequest.fetchLimit = 1
        fetchRequest.resultType = .countResultType

        do {
            let count = try context.count(for: fetchRequest)
            AppLogger.coreData("Seeding check: Found \(count) existing teams", level: .info)
            if count > 0 {
                // Mark as completed so we skip the DB query next time
                UserDefaults.standard.set(true, forKey: Self.seedingCompletedKey)
            }
            return count == 0
        } catch {
            AppLogger.coreData(
                "Seeding check failed: \(error.localizedDescription). Defaulting to true.",
                level: .warning)
            return true
        }
    }

    private func performSeeding(completion: @escaping () -> Void) {
        guard !didSeedData else {
            AppLogger.coreData("Already seeded, skipping", level: .info)
            completion()
            return
        }

        let backgroundContext = container.newBackgroundContext()
        // Configure context for optimal performance during seeding
        backgroundContext.undoManager = nil  // Don't need undo for seeding

        backgroundContext.perform { [weak self] in
            guard let self = self, !self.didSeedData else {
                completion()
                return
            }

            AppLogger.coreData("Starting data seeding on background context...", level: .info)
            os_signpost(.begin, log: Self.signpostLog, name: "Data Seeding")

            do {
                let startTime = Date()
                try self.createPresetData(in: backgroundContext)
                let createTime = Date().timeIntervalSince(startTime)
                AppLogger.coreData(
                    "Created preset data in \(String(format: "%.2f", createTime)) seconds.",
                    level: .info)

                os_signpost(.end, log: Self.signpostLog, name: "Data Seeding")
                self.didSeedData = true

                // Cache completion status to skip DB query on next launch
                UserDefaults.standard.set(true, forKey: Self.seedingCompletedKey)

                AppLogger.coreData("Data seeding completed successfully.", level: .info)
            } catch {
                AppLogger.coreData(
                    "ERROR: Data seeding failed: \(error.localizedDescription)", level: .error)
                AppLogger.coreData("ERROR DETAILS: \(error)", level: .error)
                os_signpost(.end, log: Self.signpostLog, name: "Data Seeding")
                // Still mark as seeded to prevent retry loops
                self.didSeedData = true
            }

            AppLogger.coreData("Calling completion handler...", level: .info)
            completion()
            AppLogger.coreData("Completion handler called.", level: .info)
        }
    }

    /// Creates a sample team with athletes for initial app launch
    private func createPresetData(in context: NSManagedObjectContext) throws {
        // CRITICAL: Never create preset data during tests
        guard !TestConfig.kIsRunningTests else {
            AppLogger.coreData("Skipping preset data creation in test environment.", level: .debug)
            return
        }

        // Check if teams already exist with optimized query
        let teamRequest: NSFetchRequest<Team> = Team.fetchRequest()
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
        Task { @MainActor in
            NotificationCenter.default.post(
                name: .dataSeedingProgress,
                object: nil,
                userInfo: [
                    "progress": 0.05,
                    "message": "Seeding database with sample teams...",
                    "stepName": "Data Seeding",
                ]
            )
        }

        // Load from JSON
        guard let url = Bundle.main.url(forResource: "seed_data", withExtension: "json") else {
            AppLogger.coreData("ERROR: seed_data.json not found", level: .error)
            return
        }

        let data: Data
        do {
            data = try Data(contentsOf: url)
        } catch {
            AppLogger.coreData(
                "ERROR: Failed to load seed_data.json: \(error.localizedDescription)", level: .error
            )
            return
        }

        let decoder = JSONDecoder()
        let presetTeams = try decoder.decode([SeedTeam].self, from: data)
        let totalTeams = presetTeams.count

        for (index, seedTeam) in presetTeams.enumerated() {
            let team = Team(context: context)
            team.id = UUID()
            team.name = seedTeam.name
            team.createdDate = Date()
            team.level = 1

            // Automatically create routine with Section 1
            let routine = Routine(context: context)
            routine.id = UUID()
            routine.createdDate = Date()
            routine.team = team

            let section1 = Section(context: context)
            section1.id = UUID()
            section1.name = "Section 1"
            section1.order = 1
            section1.routine = routine

            for athleteName in seedTeam.athletes {
                let athlete = Athlete(context: context)
                athlete.id = UUID()
                athlete.name = athleteName

                let parsed = AthleteNameFormatter.parseName(athleteName)
                athlete.firstName = parsed.first
                athlete.lastName = parsed.last

                athlete.team = team
            }

            let progress = 0.05 + (Double(index + 1) / Double(totalTeams)) * 0.75  // Progress from 0.05 to 0.8
            let message = "Creating team: \(seedTeam.name)"
            Task { @MainActor in
                NotificationCenter.default.post(
                    name: .dataSeedingProgress,
                    object: nil,
                    userInfo: [
                        "progress": progress,
                        "message": message,
                        "stepName": "Data Seeding",
                        "details": "\(index + 1) of \(totalTeams)",
                    ]
                )
            }
        }

        do {
            AppLogger.coreData("Saving \(totalTeams) teams with athletes...", level: .info)
            try context.save()
            // Drop cached objects to minimize memory after seeding
            context.reset()
            AppLogger.coreData("Preset teams and athletes created successfully.", level: .info)
        } catch {
            AppLogger.coreData(
                "ERROR: Failed to save preset data: \(error.localizedDescription)", level: .error)
            AppLogger.coreData("ERROR DETAILS: \(error)", level: .error)
            // Re-throw so the caller knows about the failure
            throw error
        }
    }
}

struct SeedTeam: Codable {
    let name: String
    let athletes: [String]
}
