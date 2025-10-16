import CoreData
import Foundation

/// Service for classifying skill types
class SkillTypeService {
    static let shared = SkillTypeService()
    
    private init() {}
    
    /// Check if a skill is a stunt skill
    func isStunt(_ skillName: String) -> Bool {
        let upperName = skillName.uppercased()
        return upperName.contains("STUNT") || upperName.contains("LIB") || 
               upperName.contains("EXTENSION") || upperName.contains("PREP")
    }
    
    /// Check if a skill is a toss skill
    func isToss(_ skillName: String) -> Bool {
        let upperName = skillName.uppercased()
        return upperName.contains("TOSS") || upperName.contains("BASKET")
    }
    
    /// Check if a skill is a tumbling skill
    func isTumbling(_ skillName: String) -> Bool {
        let upperName = skillName.uppercased()
        return upperName.contains("BHS") || upperName.contains("BACK") ||
               upperName.contains("HANDSPRING") || upperName.contains("TUCK") ||
               upperName.contains("LAYOUT") || upperName.contains("FULL") ||
               upperName.contains("ROUND OFF") || upperName.contains("CARTWHEEL")
    }
    
    /// Check if a skill is a jump skill
    func isJump(_ skillName: String) -> Bool {
        let upperName = skillName.uppercased()
        return upperName.contains("JUMP") || upperName.contains("TOE TOUCH") ||
               upperName.contains("PIKE") || upperName.contains("HURDLER")
    }
    
    /// Determine the type of skill (stunt, toss, tumbling, jump, or other)
    func determineSkillType(for skill: NSManagedObject) -> SkillQuantityType {
        guard let skillName = skill.value(forKey: "name") as? String else { return .individual }
        
        if isStunt(skillName) || isToss(skillName) {
            return .group
        } else {
            return .individual
        }
    }
    
    /// Calculate the current quantity (number of athletes or stunt groups assigned) for a skill
    func calculateCurrentQuantity(for skill: NSManagedObject) -> Int {
        guard let skillName = skill.value(forKey: "name") as? String else { return 0 }
        
        if isStunt(skillName) || isToss(skillName) {
            // For stunt/toss skills, count stunt groups
            if let stuntGroups = skill.value(forKey: "stuntGroups") as? NSSet {
                return stuntGroups.count
            }
        } else {
            // For individual skills, count athletes
            if let athletes = skill.value(forKey: "athletes") as? NSSet {
                return athletes.count
            }
        }
        
        return 0
    }
}
