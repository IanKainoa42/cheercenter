import CoreData
import Foundation

@objc(SkillPerformance)
public class SkillPerformance: NSManagedObject {
    @nonobjc public class func fetchRequest() -> NSFetchRequest<SkillPerformance> {
        return NSFetchRequest<SkillPerformance>(entityName: "SkillPerformance")
    }

    @NSManaged public var athleteNameSnapshot: String?
    @NSManaged public var deductionValue: Double
    @NSManaged public var id: UUID?
    @NSManaged public var notes: String?
    @NSManaged public var skillNameSnapshot: String?
    @NSManaged public var status: String?
    @NSManaged public var athlete: Athlete?
    @NSManaged public var session: PracticeSession?
    @NSManaged public var skill: Skill?
    @NSManaged public var stuntGroup: StuntGroup?
}

extension SkillPerformance: Identifiable {}
