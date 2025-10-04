//
//  SkillViewModel+Attempts.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import CoreData
import Foundation

extension SkillViewModel {
    // MARK: - Multi-Attempt Management
    func updateSkillAttemptCount(_ skill: Skill, newCount: Int, context: NSManagedObjectContext) async {
        await performCoreDataOperationAndSave(
            operation: { context in
                guard let skillInContext = context.object(with: skill.objectID) as? Skill else { return true }
                return self.applyAttemptCountUpdate(in: context, skill: skillInContext, newCount: newCount)
            }
        )
    }

    func assignStuntGroupToAttempt(_ skill: Skill, attemptNumber: Int, stuntGroup: StuntGroup?, context: NSManagedObjectContext) async {
        await performCoreDataOperationAndSave(
            operation: { context in
                guard let skillInContext = context.object(with: skill.objectID) as? Skill else { return true }
                return self.applyStuntGroupAssignment(in: context, skill: skillInContext, attemptNumber: attemptNumber, stuntGroup: stuntGroup)
            }
        )
    }

    func getSkillAttempts(_ skill: Skill) -> [SkillAttempt] {
        guard let attempts = skill.attempts as? Set<SkillAttempt> else { return [] }
        return attempts.sorted { $0.attemptNumber < $1.attemptNumber }
    }

    func getAssignedAttemptsCount(_ skill: Skill) -> Int {
        guard let attempts = skill.attempts as? Set<SkillAttempt> else { return 0 }
        return attempts.filter { $0.isAssigned }.count
    }
}
