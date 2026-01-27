import CoreData
import Foundation

/// A protocol that defines the interface for a `SkillViewModel`.
/// This is used to enable dependency injection and mocking for testing purposes.
@MainActor
protocol SkillViewModelProtocol {
    var context: NSManagedObjectContext { get }

    func isStuntOrTossSkill(_ skill: Skill) -> Bool
    func isTossSkill(_ skillName: String) -> Bool
    func assignStuntGroup(_ group: StuntGroup, to skill: Skill, context: NSManagedObjectContext)
    func unassignStuntGroup(_ group: StuntGroup, from skill: Skill, context: NSManagedObjectContext)
}
