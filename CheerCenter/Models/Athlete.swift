import Foundation
import CoreData

extension Athlete {
    convenience init(context: NSManagedObjectContext, name: String, team: Team) {
        self.init(context: context)
        self.id = UUID()
        self.name = name
        self.team = team
    }
}
