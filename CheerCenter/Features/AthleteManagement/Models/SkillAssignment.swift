//
//  SkillAssignment.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import Foundation

struct SkillAssignment: Identifiable, Hashable {
    let id = UUID()
    let skillId: UUID
    let skillName: String
    let sectionName: String
    let sectionOrder: Int16
    let difficulty: String
    let isSequence: Bool
}

/// Model representing a section of skills for an athlete
/// Used for grouping skill assignments by section name
struct EnhancedAthleteSkillSection: Identifiable {
    var id: String { sectionName }
    let sectionName: String
    let skills: [SkillAssignment]
}
