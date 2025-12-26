import CoreData
import Foundation

@objc(SkillCategory)
public class SkillCategory: NSManagedObject {
    @nonobjc public class func fetchRequest() -> NSFetchRequest<SkillCategory> {
        return NSFetchRequest<SkillCategory>(entityName: "SkillCategory")
    }

    @NSManaged public var displayOrder: Int16
    @NSManaged public var id: UUID?
    @NSManaged public var isMainCategory: Bool
    @NSManaged public var name: String?
    @NSManaged public var routines: NSSet?
    @NSManaged public var sections: NSSet?
    @NSManaged public var skills: NSSet?
}

// MARK: Generated accessors for routines
extension SkillCategory {
    @objc(addRoutinesObject:)
    @NSManaged public func addToRoutines(_ value: Routine)

    @objc(removeRoutinesObject:)
    @NSManaged public func removeFromRoutines(_ value: Routine)

    @objc(addRoutines:)
    @NSManaged public func addToRoutines(_ values: NSSet)

    @objc(removeRoutines:)
    @NSManaged public func removeFromRoutines(_ values: NSSet)
}

// MARK: Generated accessors for sections
extension SkillCategory {
    @objc(addSectionsObject:)
    @NSManaged public func addToSections(_ value: Section)

    @objc(removeSectionsObject:)
    @NSManaged public func removeFromSections(_ value: Section)

    @objc(addSections:)
    @NSManaged public func addToSections(_ values: NSSet)

    @objc(removeSections:)
    @NSManaged public func removeFromSections(_ values: NSSet)
}

// MARK: Generated accessors for skills
extension SkillCategory {
    @objc(addSkillsObject:)
    @NSManaged public func addToSkills(_ value: Skill)

    @objc(removeSkillsObject:)
    @NSManaged public func removeFromSkills(_ value: Skill)

    @objc(addSkills:)
    @NSManaged public func addToSkills(_ values: NSSet)

    @objc(removeSkills:)
    @NSManaged public func removeFromSkills(_ values: NSSet)
}

extension SkillCategory: Identifiable {}
