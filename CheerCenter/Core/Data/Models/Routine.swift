import CheerRulesKit
import CoreData
import Foundation

@objc(Routine)
public class Routine: NSManagedObject {
    @nonobjc public class func fetchRequest() -> NSFetchRequest<Routine> {
        NSFetchRequest<Routine>(entityName: "Routine")
    }

    @NSManaged public var createdDate: Date?
    @NSManaged public var id: UUID?
    @NSManaged public var jumpBlockConfigurationData: Data?
    @NSManaged public var categories: NSSet?
    @NSManaged public var practiceSessions: NSSet?
    @NSManaged public var sections: NSSet?
    @NSManaged public var skills: NSSet?
    @NSManaged public var team: Team?

    /// Computed property for accessing jump block configuration with JSON encoding/decoding
    public var jumpBlockConfiguration: JumpBlockConfiguration? {
        get {
            guard let data = jumpBlockConfigurationData else { return nil }
            return try? JSONDecoder().decode(JumpBlockConfiguration.self, from: data)
        }
        set {
            if let config = newValue {
                jumpBlockConfigurationData = try? JSONEncoder().encode(config)
            } else {
                jumpBlockConfigurationData = nil
            }
        }
    }
}

// MARK: Generated accessors for categories
extension Routine {
    @objc(addCategoriesObject:)
    @NSManaged public func addToCategories(_ value: CheerCenter.SkillCategory)

    @objc(removeCategoriesObject:)
    @NSManaged public func removeFromCategories(_ value: CheerCenter.SkillCategory)

    @objc(addCategories:)
    @NSManaged public func addToCategories(_ values: NSSet)

    @objc(removeCategories:)
    @NSManaged public func removeFromCategories(_ values: NSSet)
}

// MARK: Generated accessors for practiceSessions
extension Routine {
    @objc(addPracticeSessionsObject:)
    @NSManaged public func addToPracticeSessions(_ value: PracticeSession)

    @objc(removePracticeSessionsObject:)
    @NSManaged public func removeFromPracticeSessions(_ value: PracticeSession)

    @objc(addPracticeSessions:)
    @NSManaged public func addToPracticeSessions(_ values: NSSet)

    @objc(removePracticeSessions:)
    @NSManaged public func removeFromPracticeSessions(_ values: NSSet)
}

// MARK: Generated accessors for sections
extension Routine {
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
extension Routine {
    @objc(addSkillsObject:)
    @NSManaged public func addToSkills(_ value: Skill)

    @objc(removeSkillsObject:)
    @NSManaged public func removeFromSkills(_ value: Skill)

    @objc(addSkills:)
    @NSManaged public func addToSkills(_ values: NSSet)

    @objc(removeSkills:)
    @NSManaged public func removeFromSkills(_ values: NSSet)
}

extension Routine: Identifiable {}
