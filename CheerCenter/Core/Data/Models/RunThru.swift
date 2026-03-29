import CoreData
import Foundation

@objc(RunThru)
public class RunThru: NSManagedObject {
    @NSManaged public var id: UUID
    @NSManaged public var date: Date
    @NSManaged public var notes: String?
    @NSManaged public var team: Team?
    @NSManaged public var mistakes: NSSet?

    public var mistakesArray: [RunThruMistake] {
        (mistakes?.allObjects as? [RunThruMistake]) ?? []
    }

    public var mistakeCount: Int {
        mistakes?.count ?? 0
    }
}
