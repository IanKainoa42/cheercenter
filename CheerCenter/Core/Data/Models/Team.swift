import CoreData
import Foundation

@objc(Team)
public class Team: NSManagedObject {
    @nonobjc public class func fetchRequest() -> NSFetchRequest<Team> {
        NSFetchRequest<Team>(entityName: "Team")
    }

    @NSManaged public var ageCategory: String?
    @NSManaged public var ageDivision: String?
    @NSManaged public var configuredAthleteCount: Int16
    @NSManaged public var createdDate: Date?
    @NSManaged public var division: String?
    @NSManaged public var id: UUID?
    @NSManaged public var level: Int16
    @NSManaged public var name: String?
    @NSManaged public var sizeClass: String?
    @NSManaged public var tier: String?
    @NSManaged public var athletes: NSSet?
    @NSManaged public var competitions: NSSet?
    @NSManaged public var practiceSessions: NSSet?
    @NSManaged public var routine: Routine?
    @NSManaged public var stuntGroups: NSSet?
}

// MARK: Generated accessors for athletes
extension Team {
    @objc(addAthletesObject:)
    @NSManaged public func addToAthletes(_ value: Athlete)

    @objc(removeAthletesObject:)
    @NSManaged public func removeFromAthletes(_ value: Athlete)

    @objc(addAthletes:)
    @NSManaged public func addToAthletes(_ values: NSSet)

    @objc(removeAthletes:)
    @NSManaged public func removeFromAthletes(_ values: NSSet)
}

// MARK: Generated accessors for competitions
extension Team {
    @objc(addCompetitionsObject:)
    @NSManaged public func addToCompetitions(_ value: Competition)

    @objc(removeCompetitionsObject:)
    @NSManaged public func removeFromCompetitions(_ value: Competition)

    @objc(addCompetitions:)
    @NSManaged public func addToCompetitions(_ values: NSSet)

    @objc(removeCompetitions:)
    @NSManaged public func removeFromCompetitions(_ values: NSSet)
}

// MARK: Generated accessors for practiceSessions
extension Team {
    @objc(addPracticeSessionsObject:)
    @NSManaged public func addToPracticeSessions(_ value: PracticeSession)

    @objc(removePracticeSessionsObject:)
    @NSManaged public func removeFromPracticeSessions(_ value: PracticeSession)

    @objc(addPracticeSessions:)
    @NSManaged public func addToPracticeSessions(_ values: NSSet)

    @objc(removePracticeSessions:)
    @NSManaged public func removeFromPracticeSessions(_ values: NSSet)
}

// MARK: Generated accessors for stuntGroups
extension Team {
    @objc(addStuntGroupsObject:)
    @NSManaged public func addToStuntGroups(_ value: StuntGroup)

    @objc(removeStuntGroupsObject:)
    @NSManaged public func removeFromStuntGroups(_ value: StuntGroup)

    @objc(addStuntGroups:)
    @NSManaged public func addToStuntGroups(_ values: NSSet)

    @objc(removeStuntGroups:)
    @NSManaged public func removeFromStuntGroups(_ values: NSSet)
}

extension Team: Identifiable {}
