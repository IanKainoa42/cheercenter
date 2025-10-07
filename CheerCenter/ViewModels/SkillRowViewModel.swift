import Foundation
import CoreData
import SwiftUI

/// View model for handling skill row presentation logic
@MainActor
class SkillRowViewModel: ObservableObject {
    private let skillViewModel: SkillViewModel
    
    init(skillViewModel: SkillViewModel) {
        self.skillViewModel = skillViewModel
    }
    
    /// Check if a skill is assigned to athletes or stunt groups
    func isAssigned(_ skill: Skill) -> Bool {
        // Check if this is a stunt/toss skill (uses stunt group assignment)
        if skillViewModel.isStuntSkill(skill.name ?? "") || skillViewModel.isTossSkill(skill.name ?? "") {
            // For multi-attempt skills, check if all attempts are assigned
            if skill.attemptCount > 1 {
                return skillViewModel.getAssignedAttemptsCount(skill) == skill.attemptCount
            } else {
                return !(skill.stuntGroups?.allObjects.isEmpty ?? true)
            }
        } else {
            // For individual skills (tumbling, jumps), check athlete assignments
            return !(skill.athletes?.allObjects.isEmpty ?? true)
        }
    }
    
    /// Get the count of skill instances (athletes or stunt groups)
    func getSkillInstanceCount(_ skill: Skill) -> Int {
        // Check if this is a stunt/toss skill (uses stunt group assignment)
        if skillViewModel.isStuntSkill(skill.name ?? "") || skillViewModel.isTossSkill(skill.name ?? "") {
            // For multi-attempt skills, count stunt group instances across all attempts
            if skill.attemptCount > 1 {
                let attempts = skillViewModel.getSkillAttempts(skill)
                return attempts.compactMap { attempt in
                    return attempt.stuntGroup != nil ? 1 : 0
                }.reduce(0, +)
            } else {
                // For stunt groups: 1 stunt group = 1 skill instance (regardless of group size)
                if let stuntGroups = skill.stuntGroups as? Set<StuntGroup> {
                    return stuntGroups.count
                }
                return 0
            }
        } else {
            // For individual skills (tumbling, jumps): 1 athlete = 1 skill instance
            return skill.athletes?.count ?? 0
        }
    }
    
    /// Get assignment text for display
    func getAssignmentText(_ skill: Skill) -> String {
        // Check if this is a stunt/toss skill (uses stunt group assignment)
        if skillViewModel.isStuntSkill(skill.name ?? "") || skillViewModel.isTossSkill(skill.name ?? "") {
            // For multi-attempt skills, show attempt assignment status
            if skill.attemptCount > 1 {
                let assignedAttempts = skillViewModel.getAssignedAttemptsCount(skill)
                return "\(skill.attemptCount) attempts - \(assignedAttempts == 0 ? "none" : assignedAttempts == skill.attemptCount ? "all" : "\(assignedAttempts)") assigned"
            } else {
                // Single attempt stunt skill
                if let stuntGroups = skill.stuntGroups as? Set<StuntGroup>, !stuntGroups.isEmpty {
                    let groupNames = stuntGroups.compactMap { $0.name }.joined(separator: ", ")
                    let totalMembers = stuntGroups.reduce(0) { total, group in
                        var memberCount = 0
                        if group.flyer != nil { memberCount += 1 }
                        if group.spotter != nil { memberCount += 1 }
                        if group.mainBase != nil { memberCount += 1 }
                        if group.sideBase != nil { memberCount += 1 }
                        if group.frontSpot != nil { memberCount += 1 }
                        return total + memberCount
                    }
                    if totalMembers == 0 {
                        return "\(groupNames) (no members)"
                    } else if totalMembers == 1 {
                        return "\(groupNames) (1 member)"
                    } else {
                        return "\(groupNames) (\(totalMembers) members)"
                    }
                } else {
                    return "No stunt groups assigned"
                }
            }
        } else {
            // For individual skills (tumbling, jumps)
            let instanceCount = getSkillInstanceCount(skill)
            if instanceCount == 0 {
                return "Unassigned"
            } else if instanceCount == 1 {
                return "1 athlete"
            } else {
                return "\(instanceCount) athletes"
            }
        }
    }
    
    /// Get difficulty color for display
    func getDifficultyColor(_ difficulty: String) -> Color {
        switch difficulty {
        case "Level Appropriate":
            return .blue
        case "Advanced Level Appropriate":
            return .orange
        case "Elite Level Appropriate":
            return .red
        case "Beginner":
            return .green
        case "Intermediate":
            return .yellow
        case "Advanced":
            return .orange
        case "Elite":
            return .red
        default:
            return .gray
        }
    }
}
