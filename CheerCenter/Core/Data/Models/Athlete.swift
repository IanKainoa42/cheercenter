import CoreData
import Foundation

@objc(Athlete)
public class Athlete: NSManagedObject {
    @nonobjc public class func fetchRequest() -> NSFetchRequest<Athlete> {
        return NSFetchRequest<Athlete>(entityName: "Athlete")
    }

    @NSManaged public var id: UUID?
    @NSManaged public var name: String?
    @NSManaged public var firstName: String?
    @NSManaged public var lastName: String?
    @NSManaged public var performances: NSSet?
    @NSManaged public var skills: NSSet?
    @NSManaged public var stuntGroupsAsFlyer: NSSet?
    @NSManaged public var stuntGroupsAsFrontSpot: NSSet?
    @NSManaged public var stuntGroupsAsMainBase: NSSet?
    @NSManaged public var stuntGroupsAsSideBase: NSSet?
    @NSManaged public var stuntGroupsAsSpotter: NSSet?
    @NSManaged public var team: Team?

    /// Returns the display name, preferring firstName/lastName if available, falling back to legacy name
    public var displayName: String {
        let first = firstName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let last = lastName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

        if !first.isEmpty && !last.isEmpty {
            return "\(first) \(last)"
        } else if !first.isEmpty {
            return first
        } else if !last.isEmpty {
            return last
        } else {
            return name ?? "Unknown Athlete"
        }
    }
}

// MARK: Generated accessors for performances
extension Athlete {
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
extension Athlete {
    @objc(addSkillsObject:)
    @NSManaged public func addToSkills(_ value: Skill)

    @objc(removeSkillsObject:)
    @NSManaged public func removeFromSkills(_ value: Skill)

    @objc(addSkills:)
    @NSManaged public func addToSkills(_ values: NSSet)

    @objc(removeSkills:)
    @NSManaged public func removeFromSkills(_ values: NSSet)
}

// MARK: Generated accessors for stuntGroupsAsFlyer
extension Athlete {
    @objc(addStuntGroupsAsFlyerObject:)
    @NSManaged public func addToStuntGroupsAsFlyer(_ value: StuntGroup)

    @objc(removeStuntGroupsAsFlyerObject:)
    @NSManaged public func removeFromStuntGroupsAsFlyer(_ value: StuntGroup)

    @objc(addStuntGroupsAsFlyer:)
    @NSManaged public func addToStuntGroupsAsFlyer(_ values: NSSet)

    @objc(removeStuntGroupsAsFlyer:)
    @NSManaged public func removeFromStuntGroupsAsFlyer(_ values: NSSet)
}

// MARK: Generated accessors for stuntGroupsAsFrontSpot
extension Athlete {
    @objc(addStuntGroupsAsFrontSpotObject:)
    @NSManaged public func addToStuntGroupsAsFrontSpot(_ value: StuntGroup)

    @objc(removeStuntGroupsAsFrontSpotObject:)
    @NSManaged public func removeFromStuntGroupsAsFrontSpot(_ value: StuntGroup)

    @objc(addStuntGroupsAsFrontSpot:)
    @NSManaged public func addToStuntGroupsAsFrontSpot(_ values: NSSet)

    @objc(removeStuntGroupsAsFrontSpot:)
    @NSManaged public func removeFromStuntGroupsAsFrontSpot(_ values: NSSet)
}

// MARK: Generated accessors for stuntGroupsAsMainBase
extension Athlete {
    @objc(addStuntGroupsAsMainBaseObject:)
    @NSManaged public func addToStuntGroupsAsMainBase(_ value: StuntGroup)

    @objc(removeStuntGroupsAsMainBaseObject:)
    @NSManaged public func removeFromStuntGroupsAsMainBase(_ value: StuntGroup)

    @objc(addStuntGroupsAsMainBase:)
    @NSManaged public func addToStuntGroupsAsMainBase(_ values: NSSet)

    @objc(removeStuntGroupsAsMainBase:)
    @NSManaged public func removeFromStuntGroupsAsMainBase(_ values: NSSet)
}

// MARK: Generated accessors for stuntGroupsAsSideBase
extension Athlete {
    @objc(addStuntGroupsAsSideBaseObject:)
    @NSManaged public func addToStuntGroupsAsSideBase(_ value: StuntGroup)

    @objc(removeStuntGroupsAsSideBaseObject:)
    @NSManaged public func removeFromStuntGroupsAsSideBase(_ value: StuntGroup)

    @objc(addStuntGroupsAsSideBase:)
    @NSManaged public func addToStuntGroupsAsSideBase(_ values: NSSet)

    @objc(removeStuntGroupsAsSideBase:)
    @NSManaged public func removeFromStuntGroupsAsSideBase(_ values: NSSet)
}

// MARK: Generated accessors for stuntGroupsAsSpotter
extension Athlete {
    @objc(addStuntGroupsAsSpotterObject:)
    @NSManaged public func addToStuntGroupsAsSpotter(_ value: StuntGroup)

    @objc(removeStuntGroupsAsSpotterObject:)
    @NSManaged public func removeFromStuntGroupsAsSpotter(_ value: StuntGroup)

    @objc(addStuntGroupsAsSpotter:)
    @NSManaged public func addToStuntGroupsAsSpotter(_ values: NSSet)

    @objc(removeStuntGroupsAsSpotter:)
    @NSManaged public func removeFromStuntGroupsAsSpotter(_ values: NSSet)
}

extension Athlete: Identifiable {}
