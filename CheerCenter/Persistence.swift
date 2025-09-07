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
        } else {
            // Enable automatic lightweight migration
            let storeDescription = container.persistentStoreDescriptions.first!
            storeDescription.shouldMigrateStoreAutomatically = true
            storeDescription.shouldInferMappingModelAutomatically = true
        }
        
        // Try loading the persistent store, and if migration fails, reset the database
        self.loadPersistentStoreWithErrorHandling()
        
        // Create preset teams and athletes if they don't exist (synchronously after loading)
        print("Core Data loaded, checking for preset data...")
        
        // For debugging: Reset data if needed
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("--reset-data") {
            print("Resetting app data...")
            Self.resetAllData(in: container)
        }
        // Alternative: reset data if it's been more than 30 days since last reset (development only)
        if ProcessInfo.processInfo.environment["RESET_CORE_DATA"] == "1" {
            print("Environment variable RESET_CORE_DATA=1 detected. Resetting Core Data...")
            Self.resetAllData(in: container)
        }
        #endif
        
        Self.createPresetDataIfNeeded(in: container)
        container.viewContext.automaticallyMergesChangesFromParent = true
    }
    
    private func loadPersistentStoreWithErrorHandling() {
        container.loadPersistentStores { (storeDescription, error) in
            if let error = error as NSError? {
                print("Core Data error: \(error), \(error.userInfo)")
                
                // Check if this is a migration error
                if error.code == 134110 { // Migration error
                    print("Migration error detected! Attempting to recover by resetting database...")
                    // Delete the database files and try again
                    if self.resetDatabaseFiles(storeDescription: storeDescription) {
                        print("Database files reset successfully. Reloading...")
                        // Try loading again after reset
                        self.container.loadPersistentStores { (newStoreDescription, newError) in
                            if let newError = newError {
                                print("❌ Failed to recreate database after reset: \(newError)")
                                fatalError("Could not recover from migration error: \(newError)")
                            } else {
                                print("✅ Successfully recreated Core Data database!")
                            }
                        }
                    } else {
                        fatalError("Could not reset database files for migration recovery")
                    }
                } else {
                    // For other errors, still fatal error in development
                    print("Fatal Core Data error: \(error)")
                    fatalError("Unresolved error \(error), \(error.userInfo)")
                }
            }
        }
    }
    
    private func resetDatabaseFiles(storeDescription: NSPersistentStoreDescription) -> Bool {
        guard let storeURL = storeDescription.url else {
            print("No store URL found for migration error handling")
            return false
        }
        
        print("Deleting database files at: \(storeURL)")
        let fileManager = FileManager.default
        
        do {
            // Remove main database file
            if fileManager.fileExists(atPath: storeURL.path) {
                try fileManager.removeItem(at: storeURL)
                print("✅ Deleted main database file")
            }
            
            // Remove WAL file (Write Ahead Logging)
            let walURL = storeURL.appendingPathExtension("wal")
            if fileManager.fileExists(atPath: walURL.path) {
                try fileManager.removeItem(at: walURL)
                print("✅ Deleted WAL file")
            }
            
            // Remove SHM file (Shared Memory)
            let shmURL = storeURL.appendingPathExtension("shm")
            if fileManager.fileExists(atPath: shmURL.path) {
                try fileManager.removeItem(at: shmURL)
                print("✅ Deleted SHM file")
            }
            
            return true
        } catch {
            print("❌ Failed to delete database files: \(error)")
            return false
        }
    }
    
    private static func createPresetDataIfNeeded(in container: NSPersistentContainer) {
        let context = container.viewContext
        
        // Check if teams already exist
        let teamRequest: NSFetchRequest<Team> = Team.fetchRequest()
        do {
            let existingTeams = try context.fetch(teamRequest)
            print("Found \(existingTeams.count) existing teams")
            if !existingTeams.isEmpty {
                print("Teams already exist, skipping preset data creation")
                return // Teams already exist, don't create preset data
            }
        } catch {
            print("Error checking for existing teams: \(error)")
            return
        }
        
        print("No existing teams found, creating preset data...")
        
        // Create preset teams and athletes
        let presetTeams = [
            ("Chaos 25/26", [
                "Banker, Jackson", "Battenfield, Kaylee", "Bernstein, Ashlyn", "Burke, Joee", "Cain, Rianna",
                "Chao, Dylan", "Chargualaf, Aubrey", "Chargualaf, Michaela", "Cook, Delaney", "Costa, Lacey",
                "Dennis, Jazmyn", "Dusseault, Sophia", "Haflich, Kailee", "Hawks, Khloe", "Jackson, Miles",
                "Johnson, Nicole", "Koehn, Jack", "Lafreniere, Hailey", "Lyson, Rylee", "Mann, Brennan",
                "Marinics, Scout", "Melonas, Mikenna", "Noble, Eden", "Popp, Axel", "Poppert, Paisley",
                "Scott, Ryder", "Toci, Charlotte", "Wendt, Brooklynn", "Wheelington, Sean"
            ]),
            ("Craze 25/26", [
                "Adams, Bailey", "Banville, Angel", "Berry, Madelynn", "Bond, Nadia", "Brandt, Bella",
                "Brandt, Brielle", "Busalacchi, Gabriella", "Carranza, Madelyn", "Castro, Jocelyn", "Cisneros, Selena",
                "Cloutier, Kim", "Dunsford, Kallie", "Kelley, Denali Skeigh", "Knopov, Abby", "Ko, Kensie",
                "Luangvisteh, Joanna", "Lyon, Zoey", "Malaab, Lily", "Martinez, Kalea", "Martinez, Mia",
                "Mauzy, Hadley", "Mauzy, Harper", "Micelli-Price, Savanna", "Paden, Lena", "Quirke, Caitlin",
                "Rodriguez, Olivia", "Shubert, Josie", "Spaulding, Talia", "Stitt, Fayelle", "Vaughn, Lauren"
            ]),
            ("Ferocity 25/26", [
                "Alexander, Angelea", "Arredondo, Annie", "Borjeson, Arlington", "Brown, Skylar", "Clifton, Ava",
                "Edwards, Emery", "Ely, Rose", "George, Myleigh", "Grijalva, Jasmine", "Grillos, Alexis",
                "Harvey, Savannah", "Hostetler, Raelynn", "Jackson, Neveah", "Kittle, Layla", "Kramer, Eden",
                "Krewson, Tabitha", "McAvene, Presley", "Pollett, Kayla", "Redhead, Reona", "Roberts, Kylie",
                "Rookus, Torrey", "Sanders, Amani", "Santana, Maya", "Sewell, Bella", "Swanson, Raelynn",
                "Ulloa, Alaynah", "Williams, Ja'Leyah"
            ]),
            ("Frenzy 25/26", [
                "Bennett, Kensie", "Burns, Lily", "Deer, Zoe", "Duke, Kennedy", "Fortuna, Melody",
                "Gillespie, Paisley", "Hernandez, Savannah", "Hollister, Sofia", "Jones, Desirey", "Jones, Katelyn",
                "Kidwell, Kaitlyn", "Kilgore, Vanessa", "Krushensky, Ella", "Lopez, Tessa", "McDuffee, Jillian",
                "Poulin, Madeline", "Quiazon, London", "Renteria, Melinda", "Rivera, Yelena", "Sewell, Alyssa",
                "Skipper, Anaaya", "Taggart, Ella", "Torres, Bibiana", "Zarate, Serenity"
            ]),
            ("Gossip 25/26", [
                "Boisvert, Alexis", "Bosch, Julia", "Burke, Joee", "Campillo, Alyx", "Carnley, Isabelle",
                "Clemons, Khloe", "Costa, Lacey", "Deal, Brielle", "Dunn, Reese", "Dusseault, Sophia",
                "Epperson, Annabelle", "Hawks, Khloe", "Herrera, Sophia", "Kent, Kaila", "Kuy, Everly",
                "Lebeck, Ainsley", "Ligon, Mikayla", "Lovering, Jennaca", "Morrin, Lily", "Penfold, Ava",
                "Poppert, Paisley", "Rivera, Tiana", "Rodriguez, Mia", "Shetler, Presley", "Talia, Chloe",
                "Tamisiea, Chloe", "Thomas, Mya", "Wendt, Brooklynn", "Wilson, Lillian"
            ]),
            ("Havoc 25/26", [
                "Anderson, Kamdyn", "Berry, Zoey", "Borjeson, Arlington", "Brandt, Brielle", "Carranza, Aubree",
                "de Jong, Aria", "Eisenman, Kenzie", "Ely, Rose", "Garcia, Avery", "Goodrich, Brooklyn",
                "Grant, Riyah", "Habib, Mila", "Hubbard, Odyssey", "Kelley, Lucy", "Kozak, Quinn",
                "Lane, Hailey", "Lavers, Aspen", "Leatherman, Harper", "Martindell, Emily", "McPherson, Nia",
                "Moore, Kaylin", "Nystrom, Zoey", "Pascucci, Mila", "Ross-Tait, Phoenix", "Shubert, Josie",
                "Smith, Madilyn", "Thomas, Everlee", "Thompson, Taylor", "Uribe, River", "Vargas, Laila"
            ]),
            ("Mutiny 25/26", [
                "Banker, Jasmine", "Carranza, Sadie", "Cox, Paiton", "Garcin, Eloise", "Knight, Alana",
                "Krewson, Kori", "Masters, Alana", "Reyes, Annaliz", "Scott, Kaia", "Teachout, Leila",
                "Viramontes-Marron, Victoria", "Vo, Adalynn"
            ]),
            ("Rebellion 25/26", [
                "Brown, Sekai", "Carrillo, Kataleya", "Castillejos, Valentina", "Cox, Paiton", "Escalante, Alexis \"Lexi\"",
                "Flannery, Brynn", "Gamboa-Anzar, Valentina", "Grant, Riyah", "Hiney, Cora", "Knight, Alana",
                "Lee, Cecilia", "Martin, Lily", "Morrow, Madison", "Pardue, Haley", "Pintor, Lailani",
                "Pollard, Kassidy", "Roberts, Sophie", "Salmond, Alexis", "Teachout, Leila", "Uribe, River",
                "Villa, Gabriella", "Vo, Adalynn"
            ]),
            ("Rogue 25/26", [
                "Andrade, Violet", "Arce, Janel", "Becker, Natalie", "Carrillo, Alina", "Dixon, Kara",
                "Dunn, Reese", "Enriquez, Aaliyah", "Ferrin, Kylieann", "Figueroa, Ariana", "Garcia, Jordan",
                "Gullberg, Pearl", "Izaguirre, Adrianna", "Jones, Mackenzie", "Mann, Brennan", "McKittrick, Caylee",
                "Melonas, Mikenna", "Mills, Alexis", "Moffat, Bella", "Moore, Laney", "Popp, Axel",
                "Poukkula, America", "Provenzano, Giada", "Provenzano, Silvana", "Rammelsberg, Hayden", "Scott, Ryder",
                "Smith, Elliot", "Storms, Carson", "Thomas, Leana", "Torres, Layla", "Triplett, Madelyn",
                "Wheelington, Sean", "Young, Reese"
            ]),
            ("Senior Smack 25/26", [
                "Allen, Olivia", "Azhocar, Chloe", "Barker, Kylie", "Carter-Dyresen, Violet", "Cason, Karoline",
                "Davis, Sadie", "Edwards, Rachel", "Gomez, Alex", "Grunstad, Madison", "Kennard, Bryn",
                "Khouri, Mia", "Kozak, Quinn", "Lavers, Aspen", "Leach, Jordan", "Leon, Sofia",
                "Lomas, Bailey", "Mason Schmidt, Katalina", "Pascucci, Avery", "Rodriguez, Ariel", "Rodriguez, Aubrey",
                "Santana, Isabella", "Simmons, Savannah", "Slatinsky, Harper", "Smith, Madilyn", "Yanez, Alli",
                "Young, Phoebe"
            ]),
            ("Venom 25/26", [
                "Arnaudy, Elodie", "Battenfield, Kaylee", "Brakenbury, Anika", "Clagett, Riley", "Deleon, Jaidyn",
                "Diaz, Maya", "Grant, Tatum", "Hendry, Jarrett", "Hendry, Mackayla", "Holmes, Hailey",
                "Jackson, Miles", "Noble, Eden", "Penfold, Ella", "Remaly, Kailani", "Samuel, Miya",
                "Scharf, Addison", "Wheelington, Taylor"
            ])
        ]
        
        for (teamName, athleteNames) in presetTeams {
            let team = Team(context: context)
            team.id = UUID()
            team.name = teamName
            team.createdDate = Date()
            
            for athleteName in athleteNames {
                let athlete = Athlete(context: context)
                athlete.id = UUID()
                athlete.name = athleteName
                athlete.team = team
            }
        }
        
        do {
            try context.save()
            print("Preset teams and athletes created successfully")
            
            // Verify the data was saved
            let verifyRequest: NSFetchRequest<Team> = Team.fetchRequest()
            let savedTeams = try context.fetch(verifyRequest)
            print("Verification: Found \(savedTeams.count) teams after creation")
            for team in savedTeams {
                print("  - \(team.name ?? "Unnamed"): \(team.athletes?.count ?? 0) athletes")
            }
        } catch {
            print("Error creating preset data: \(error)")
        }
    }
    
    #if DEBUG
    private static func resetAllData(in container: NSPersistentContainer) {
        let context = container.viewContext
        
        // Delete all existing data for all entities
        let entities = ["Team", "Athlete", "Routine", "Section", "Skill"]
        
        for entityName in entities {
            let request: NSFetchRequest<NSFetchRequestResult> = NSFetchRequest(entityName: entityName)
            let deleteRequest = NSBatchDeleteRequest(fetchRequest: request)
            
            do {
                try context.execute(deleteRequest)
                print("Deleted all \(entityName) entities")
            } catch {
                print("Error deleting \(entityName): \(error)")
            }
        }
        
        do {
            try context.save()
            print("All data reset successfully")
        } catch {
            print("Error saving after reset: \(error)")
        }
    }
    #endif
}
