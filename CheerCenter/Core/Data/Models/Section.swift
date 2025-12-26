import CoreData
import Foundation

@objc(Section)
public class Section: NSManagedObject {
    @nonobjc public class func fetchRequest() -> NSFetchRequest<Section> {
        return NSFetchRequest<Section>(entityName: "Section")
    }

    @NSManaged public var id: UUID?
    @NSManaged public var name: String?
    @NSManaged public var order: Int16
    @NSManaged public var categories: NSSet?
    @NSManaged public var routine: Routine?
    @NSManaged public var skills: NSSet?
}

// MARK: Generated accessors for categories
extension Section {
    @objc(addCategoriesObject:)
    @NSManaged public func addToCategories(_ value: SkillCategory)

    @objc(removeCategoriesObject:)
    @NSManaged public func removeFromCategories(_ value: SkillCategory)

    @objc(addCategories:)
    @NSManaged public func addToCategories(_ values: NSSet)

    @objc(removeCategories:)
    @NSManaged public func removeFromCategories(_ values: NSSet)
}

// MARK: Generated accessors for skills
extension Section {
    @objc(addSkillsObject:)
    @NSManaged public func addToSkills(_ value: Skill)

    @objc(removeSkillsObject:)
    @NSManaged public func removeFromSkills(_ value: Skill)

    @objc(addSkills:)
    @NSManaged public func addToSkills(_ values: NSSet)

    @objc(removeSkills:)
    @NSManaged public func removeFromSkills(_ values: NSSet)
}

extension Section: Identifiable {}
