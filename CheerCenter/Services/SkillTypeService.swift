import Foundation
import CoreData

// MARK: - Skill Type Service

/// Service responsible for determining skill types and managing skill quantity logic.
/// 
/// This service analyzes skills to determine their appropriate quantity type (individual, group, or multi-attempt)
/// and provides methods to calculate current quantities based on those types. It integrates with the
/// OfficialSkillsData service to classify skills according to official cheerleading skill categories.
///
/// Usage:
/// ```swift
/// let skillType = SkillTypeService.shared.determineSkillType(for: skill)
/// let quantity = SkillTypeService.shared.calculateCurrentQuantity(for: skill)
/// let label = skillType.quantityLabel // Uses extension from SharedTypes
/// ```
class SkillTypeService {
    static let shared = SkillTypeService()
    
    // MARK: - Constants
    
    /// Minimum attempt count to be considered a multi-attempt skill
    private static let MIN_MULTI_ATTEMPT_COUNT: Int16 = 2
    
    // MARK: - Initialization
    
    private init() {}
    
    // MARK: - Skill Type Determination
    
    /// Determines the skill quantity type for a given skill
    /// - Parameter skill: The skill to analyze
    /// - Returns: The appropriate SkillQuantityType
    func determineSkillType(for skill: Skill) -> SkillQuantityType {
        // First validate skill name before checking attempt count
        guard let skillName = skill.name, !skillName.isEmpty else {
            return .individual
        }
        
        // Check if this is a multi-attempt skill
        if skill.attemptCount >= Self.MIN_MULTI_ATTEMPT_COUNT {
            return .multiAttempt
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
    
    // MARK: - Quantity Calculation
    
    /// Calculates the current quantity for a skill based on its type
    /// - Parameter skill: The skill to analyze
    /// - Returns: The current quantity count
    func calculateCurrentQuantity(for skill: Skill) -> Int {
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
}
