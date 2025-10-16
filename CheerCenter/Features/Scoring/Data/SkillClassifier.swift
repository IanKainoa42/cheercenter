import Foundation

// MARK: - Skill Classification

/// Pure skill classification functions
public struct SkillClassifier: Sendable {
    let standingTumblingSkillNames: Set<String>
    let runningTumblingSkillNames: Set<String>
    let stuntSkillNames: Set<String>
    let tossSkillNames: Set<String>
    let jumpSkillKeywords: [String]
    
    init(standingTumbling: Set<String>, runningTumbling: Set<String>,
         stunts: Set<String>, tosses: Set<String>, jumpKeywords: [String]) {
        self.standingTumblingSkillNames = standingTumbling
        self.runningTumblingSkillNames = runningTumbling
        self.stuntSkillNames = stunts
        self.tossSkillNames = tosses
        self.jumpSkillKeywords = jumpKeywords
    }
    
    func isStandingTumblingSkill(_ skillName: String) -> Bool {
        standingTumblingSkillNames.contains(skillName.uppercased())
    }
    
    func isRunningTumblingSkill(_ skillName: String) -> Bool {
        runningTumblingSkillNames.contains(skillName.uppercased())
    }
    
    func isStuntSkill(_ skillName: String) -> Bool {
        stuntSkillNames.contains(skillName.uppercased())
    }
    
    func isTossSkill(_ skillName: String) -> Bool {
        tossSkillNames.contains(skillName.uppercased())
    }
    
    func isJumpSkill(_ skillName: String) -> Bool {
        let upperSkillName = skillName.uppercased()
        return jumpSkillKeywords.contains { upperSkillName.contains($0) }
    }
    
    func isPyramidSection(_ sectionName: String?) -> Bool {
        guard let sectionName = sectionName else { return false }
        return sectionName.lowercased().contains("pyramid")
    }
}
