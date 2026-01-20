import CoreData
import Foundation

@objc(Skill)
public class Skill: NSManagedObject {
    @nonobjc public class func fetchRequest() -> NSFetchRequest<Skill> {
        return NSFetchRequest<Skill>(entityName: "Skill")
    }

    @NSManaged public var difficulty: String?
    @NSManaged public var definitionId: UUID?
    @NSManaged public var displayOrder: Int16
    @NSManaged public var id: UUID?
    @NSManaged public var isSequence: Bool
    @NSManaged public var isSpecialized: Bool
    @NSManaged public var name: String?
    @NSManaged public var sectionName: String?
    @NSManaged public var sectionOrder: Int16
    @NSManaged public var sectionType: String?
    @NSManaged public var sequenceSkills: String?
    @NSManaged public var athletes: NSSet?
    @NSManaged public var category: SkillCategory?
    @NSManaged public var childSkills: NSSet?
    @NSManaged public var parentSequence: Skill?
    @NSManaged public var performances: NSSet?
    @NSManaged public var routine: Routine?
    @NSManaged public var section: Section?
    @NSManaged public var stuntGroups: NSSet?
    @NSManaged public var competitionDeductions: NSSet?
}

// MARK: Generated accessors for athletes
extension Skill {
    @objc(addAthletesObject:)
    @NSManaged public func addToAthletes(_ value: Athlete)

    @objc(removeAthletesObject:)
    @NSManaged public func removeFromAthletes(_ value: Athlete)

    @objc(addAthletes:)
    @NSManaged public func addToAthletes(_ values: NSSet)

    @objc(removeAthletes:)
    @NSManaged public func removeFromAthletes(_ values: NSSet)
}

// MARK: Generated accessors for childSkills
extension Skill {
    @objc(addChildSkillsObject:)
    @NSManaged public func addToChildSkills(_ value: Skill)

    @objc(removeChildSkillsObject:)
    @NSManaged public func removeFromChildSkills(_ value: Skill)

    @objc(addChildSkills:)
    @NSManaged public func addToChildSkills(_ values: NSSet)

    @objc(removeChildSkills:)
    @NSManaged public func removeFromChildSkills(_ values: NSSet)
}

// MARK: Generated accessors for performances
extension Skill {
    @objc(addPerformancesObject:)
    @NSManaged public func addToPerformances(_ value: SkillPerformance)

    @objc(removePerformancesObject:)
    @NSManaged public func removeFromPerformances(_ value: SkillPerformance)

    @objc(addPerformances:)
    @NSManaged public func addToPerformances(_ values: NSSet)

    @objc(removePerformances:)
    @NSManaged public func removeFromPerformances(_ values: NSSet)
}

// MARK: Generated accessors for stuntGroups
extension Skill {
    @objc(addStuntGroupsObject:)
    @NSManaged public func addToStuntGroups(_ value: StuntGroup)

    @objc(removeStuntGroupsObject:)
    @NSManaged public func removeFromStuntGroups(_ value: StuntGroup)

    @objc(addStuntGroups:)
    @NSManaged public func addToStuntGroups(_ values: NSSet)

    @objc(removeStuntGroups:)
    @NSManaged public func removeFromStuntGroups(_ values: NSSet)
}

// MARK: Generated accessors for competitionDeductions
extension Skill {
    @objc(addCompetitionDeductionsObject:)
    @NSManaged public func addToCompetitionDeductions(_ value: CompetitionDeduction)

    @objc(removeCompetitionDeductionsObject:)
    @NSManaged public func removeFromCompetitionDeductions(_ value: CompetitionDeduction)

    @objc(addCompetitionDeductions:)
    @NSManaged public func addToCompetitionDeductions(_ values: NSSet)

    @objc(removeCompetitionDeductions:)
    @NSManaged public func removeFromCompetitionDeductions(_ values: NSSet)
}

extension Skill: Identifiable {}
