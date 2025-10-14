//
//  StuntGroupNamingUtils.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import Foundation
import CoreData

/// Shared utilities for stunt group naming and generation
struct StuntGroupNamingUtils {
    
    /// Generate a name for a stunt group based on the skill
    static func generateName(for skill: Skill) -> String {
        let skillName = skill.name ?? "Stunt"
        let cleanName = skillName.replacingOccurrences(of: " ", with: "")
        return "\(cleanName)Group"
    }
    
    /// Generate a name for a stunt group based on skill name string
    static func generateName(for skillName: String) -> String {
        let cleanSkillName = skillName.replacingOccurrences(of: " ", with: "")
        return "\(cleanSkillName)Group"
    }
    
    /// Generate a name for a stunt group based on flyer name
    static func generateNameFromFlyer(_ flyer: Athlete?) -> String {
        if let flyer = flyer,
           let name = flyer.name?.trimmingCharacters(in: .whitespacesAndNewlines),
           !name.isEmpty {
            return name
        }
        return "Unnamed Group"
    }
}
