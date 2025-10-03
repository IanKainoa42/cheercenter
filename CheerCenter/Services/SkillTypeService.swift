import Foundation
import CoreData

// MARK: - Skill Type Service

/// Service responsible for determining skill types and managing skill quantity logic
class SkillTypeService {
    static let shared = SkillTypeService()
    
    private init() {}
    
    /// Determines the skill quantity type for a given skill
    /// - Parameter skill: The skill to analyze
    /// - Returns: The appropriate SkillQuantityType
    func determineSkillType(for skill: Skill) -> SkillQuantityType {
        // First check if this is a multi-attempt skill
        if skill.attemptCount > 1 {
            return .multiAttempt
        }
        
        guard let skillName = skill.name else {
            return .individual
        }
        
        // Use official skill classification methods
        if OfficialSkillsData.shared.isStuntSkill(skillName) || 
           OfficialSkillsData.shared.isTossSkill(skillName) {
            return .group
        } else if OfficialSkillsData.shared.isTumblingSkill(skillName) || 
                  OfficialSkillsData.shared.isJumpSkill(skillName) {
            return .individual
        } else {
            return .individual // Default to individual
        }
    }
    
    /// Gets the current quantity for a skill based on its type
    /// - Parameter skill: The skill to analyze
    /// - Returns: The current quantity count
    func getCurrentQuantity(for skill: Skill) -> Int {
        let skillType = determineSkillType(for: skill)
        
        switch skillType {
        case .individual:
            return skill.athletes?.count ?? 0
        case .group:
            return skill.stuntGroups?.count ?? 0
        case .multiAttempt:
            return Int(skill.attemptCount)
        }
    }
    
    /// Gets the appropriate label for quantity management
    /// - Parameter skillType: The skill quantity type
    /// - Returns: The label string
    func getQuantityLabel(for skillType: SkillQuantityType) -> String {
        switch skillType {
        case .individual:
            return "Athletes Assigned"
        case .group:
            return "Stunt Groups"
        case .multiAttempt:
            return "Attempts"
        }
    }
}
