import CoreData
import Foundation

@objc(StuntGroup)
public class StuntGroup: NSManagedObject {
    @nonobjc public class func fetchRequest() -> NSFetchRequest<StuntGroup> {
        return NSFetchRequest<StuntGroup>(entityName: "StuntGroup")
    }

    @NSManaged public var createdDate: Date?
    @NSManaged public var id: UUID?
    @NSManaged public var name: String?
    @NSManaged public var flyer: Athlete?
    @NSManaged public var frontSpot: Athlete?
    @NSManaged public var mainBase: Athlete?
    @NSManaged public var performances: NSSet?
    @NSManaged public var sideBase: Athlete?
    @NSManaged public var skills: NSSet?
    @NSManaged public var spotter: Athlete?
    @NSManaged public var team: Team?
}

// MARK: Generated accessors for performances
extension StuntGroup {
    @objc(addPerformancesObject:)
    @NSManaged public func addToPerformances(_ value: SkillPerformance)

    @objc(removePerformancesObject:)
    @NSManaged public func removeFromPerformances(_ value: SkillPerformance)

    @objc(addPerformances:)
    @NSManaged public func addToPerformances(_ values: NSSet)

    @objc(removePerformances:)
    @NSManaged public func removeFromPerformances(_ values: NSSet)
}

// MARK: Generated accessors for skills
extension StuntGroup {
    @objc(addSkillsObject:)
    @NSManaged public func addToSkills(_ value: Skill)

    @objc(removeSkillsObject:)
    @NSManaged public func removeFromSkills(_ value: Skill)

    @objc(addSkills:)
    @NSManaged public func addToSkills(_ values: NSSet)

    @objc(removeSkills:)
    @NSManaged public func removeFromSkills(_ values: NSSet)
}

extension StuntGroup: Identifiable {}
