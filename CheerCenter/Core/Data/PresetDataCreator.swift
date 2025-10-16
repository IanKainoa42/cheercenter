import Foundation
import CoreData

// MARK: - Preset Data Creation

struct PresetDataCreator {
    
    static func createPresetTeams(in context: NSManagedObjectContext) {
        // Check if teams already exist with optimized query
        let teamRequest = NSFetchRequest<NSManagedObject>(entityName: "Team")
        teamRequest.fetchLimit = 1 // Only need to check if any exist
        teamRequest.resultType = .countResultType // More efficient count query
        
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
        let presetTeams = getPresetTeamsData()
        
        for (teamName, athleteNames) in presetTeams {
            guard let teamEntity = NSEntityDescription.entity(forEntityName: "Team", in: context) else {
                fatalError("Failed to find Team entity description in background context.")
            }
            let team = NSManagedObject(entity: teamEntity, insertInto: context)
            team.setValue(UUID(), forKey: "id")
            team.setValue(teamName, forKey: "name")
            team.setValue(Date(), forKey: "createdDate")
            team.setValue(1, forKey: "level")
            
            createAthletesForTeam(team: team, athleteNames: athleteNames, in: context)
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
    
    private static func createAthletesForTeam(team: NSManagedObject, athleteNames: [String], in context: NSManagedObjectContext) {
        for athleteName in athleteNames {
            guard let athleteEntity = NSEntityDescription.entity(forEntityName: "Athlete", in: context) else {
                fatalError("Failed to find Athlete entity description in background context.")
            }
            let athlete = NSManagedObject(entity: athleteEntity, insertInto: context)
            athlete.setValue(UUID(), forKey: "id")
            athlete.setValue(athleteName, forKey: "name")
            athlete.setValue(team, forKey: "team")
        }
    }
    
    private static func getPresetTeamsData() -> [(String, [String])] {
        return [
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
    }
}
