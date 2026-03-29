import CoreData
import Foundation

@objc(RunThruMistake)
public class RunThruMistake: NSManagedObject {
    @NSManaged public var id: UUID
    @NSManaged public var mistakeType: String
    @NSManaged public var sectionName: String
    @NSManaged public var groupName: String?
    @NSManaged public var athleteName: String?
    @NSManaged public var skillName: String
    @NSManaged public var timestamp: Date
    @NSManaged public var runThru: RunThru?
}
