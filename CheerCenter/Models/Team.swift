import Foundation
import CoreData

extension Team {
    convenience init(context: NSManagedObjectContext, name: String) {
        self.init(context: context)
        self.id = UUID()
        self.name = name
        self.createdDate = Date()
    }
    
    var athletesArray: [Athlete] {
        let set = athletes as? Set<Athlete> ?? []
        return set.sorted { $0.name < $1.name }
    }
}
