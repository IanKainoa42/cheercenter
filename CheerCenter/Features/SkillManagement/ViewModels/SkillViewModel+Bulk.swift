//
//  SkillViewModel+Bulk.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import CoreData
import Foundation

extension SkillViewModel {
    // MARK: - Bulk Assignment
    func bulkAssignStuntGroups(_ stuntGroups: [NSManagedObject], to skills: [NSManagedObject], context: NSManagedObjectContext) {
        Task {
            await performCoreDataOperationAndSave(
                operation: { backgroundContext in
                    let skillIDs = skills.map { $0.objectID }
                    let stuntGroupIDs = stuntGroups.map { $0.objectID }
                    for skillID in skillIDs {
                        let skillInContext = backgroundContext.object(with: skillID)
                        if let skill = skillInContext as? Skill {
                            for stuntGroupID in stuntGroupIDs {
                                let stuntGroupInContext = backgroundContext.object(with: stuntGroupID)
                                if let stuntGroup = stuntGroupInContext as? StuntGroup { skill.addToStuntGroups(stuntGroup) }
                            }
                        }
                    }
                    return true
                },
                onSuccess: { (_: Bool) in
                    Task { @MainActor in
                        context.refreshAllObjects()
                        self.notifyAssignmentChange()
                    }
                }
            )
        }
    }

    func bulkAssignAthletes(_ athletes: [NSManagedObject], to skills: [NSManagedObject], context: NSManagedObjectContext) {
        // Filter out stunt/toss skills to prevent individual athlete assignment
        let individualSkills = skills.filter { skill in
            guard let skillObject = skill as? Skill else { return false }
            return !isStuntOrTossSkill(skillObject)
        }
        
        if individualSkills.count != skills.count {
            let stuntTossSkills = skills.filter { skill in
                guard let skillObject = skill as? Skill else { return false }
                return isStuntOrTossSkill(skillObject)
            }
            print("🚫 Skipping stunt/toss skills in bulk assignment: \(stuntTossSkills.map { $0.value(forKey: "name") ?? "Unknown" })")
        }
        
        guard !individualSkills.isEmpty else {
            print("🚫 No individual skills to assign athletes to")
            return
        }
        
        Task {
            await performCoreDataOperationAndSave(
                operation: { backgroundContext in
                    let skillIDs = individualSkills.map { $0.objectID }
                    let athleteIDs = athletes.map { $0.objectID }
                    for skillID in skillIDs {
                        let skillInContext = backgroundContext.object(with: skillID)
                        let skillAthletes = skillInContext.mutableSetValue(forKey: "athletes")
                        for athleteID in athleteIDs {
                            let athleteInContext = backgroundContext.object(with: athleteID)
                            skillAthletes.add(athleteInContext)
                            let athleteSkills = athleteInContext.mutableSetValue(forKey: "skills")
                            athleteSkills.add(skillInContext)
                        }
                    }
                    return true
                },
                onSuccess: { (_: Bool) in self.notifyAssignmentChange() }
            )
        }
    }
}
