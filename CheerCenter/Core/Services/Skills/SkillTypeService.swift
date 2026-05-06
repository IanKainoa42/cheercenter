import CoreData
import Foundation

/// Service for classifying skill types
class SkillTypeService {
    static let shared = SkillTypeService()
    
    // ⚡ Bolt: Pre-compiled regexes for O(1) complexity allocations to replace O(N) chained string comparisons
    private static let stuntRegex = try! NSRegularExpression(pattern: "STUNT|LIB|EXTENSION|PREP", options: .caseInsensitive)
    private static let tossRegex = try! NSRegularExpression(pattern: "TOSS|BASKET", options: .caseInsensitive)
    private static let tumblingRegex = try! NSRegularExpression(pattern: "BHS|BACK|HANDSPRING|TUCK|LAYOUT|FULL|ROUND OFF|CARTWHEEL", options: .caseInsensitive)
    private static let jumpRegex = try! NSRegularExpression(pattern: "JUMP|TOE TOUCH|PIKE|HURDLER", options: .caseInsensitive)

    private init() {}
    
    /// Check if a skill is a stunt skill
    func isStunt(_ skillName: String) -> Bool {
        let range = NSRange(location: 0, length: skillName.utf16.count)
        return Self.stuntRegex.firstMatch(in: skillName, range: range) != nil
    }
    
    /// Check if a skill is a toss skill
    func isToss(_ skillName: String) -> Bool {
        let range = NSRange(location: 0, length: skillName.utf16.count)
        return Self.tossRegex.firstMatch(in: skillName, range: range) != nil
    }
    
    /// Check if a skill is a tumbling skill
    func isTumbling(_ skillName: String) -> Bool {
        let range = NSRange(location: 0, length: skillName.utf16.count)
        return Self.tumblingRegex.firstMatch(in: skillName, range: range) != nil
    }
    
    /// Check if a skill is a jump skill
    func isJump(_ skillName: String) -> Bool {
        let range = NSRange(location: 0, length: skillName.utf16.count)
        return Self.jumpRegex.firstMatch(in: skillName, range: range) != nil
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
