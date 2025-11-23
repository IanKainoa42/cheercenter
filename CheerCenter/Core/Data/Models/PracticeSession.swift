import CoreData
import Foundation

@objc(PracticeSession)
public class PracticeSession: NSManagedObject {
    @nonobjc public class func fetchRequest() -> NSFetchRequest<PracticeSession> {
        return NSFetchRequest<PracticeSession>(entityName: "PracticeSession")
    }

    @NSManaged public var date: Date?
    @NSManaged public var focus: String?
    @NSManaged public var id: UUID?
    @NSManaged public var notes: String?
    @NSManaged public var performances: NSSet?
    @NSManaged public var routine: Routine?
    @NSManaged public var team: Team?
}

// MARK: Generated accessors for performances
extension PracticeSession {
    @objc(addPerformancesObject:)
    @NSManaged public func addToPerformances(_ value: SkillPerformance)

    @objc(removePerformancesObject:)
    @NSManaged public func removeFromPerformances(_ value: SkillPerformance)

    @objc(addPerformances:)
    @NSManaged public func addToPerformances(_ values: NSSet)

    @objc(removePerformances:)
    @NSManaged public func removeFromPerformances(_ values: NSSet)
}

extension PracticeSession: Identifiable {}
