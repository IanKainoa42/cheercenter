//
//  AthleteManagementModels.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import Foundation

// MARK: - Athlete Skill Statistics

struct AthleteSkillStats {
    let totalSkills: Int
    let sections: [String]
    let sequenceSkills: Int
    
    var hasSkills: Bool {
        totalSkills > 0
    }
    
    var sectionCount: Int {
        sections.count
    }
    
    static let empty = AthleteSkillStats(
        totalSkills: 0,
        sections: [],
        sequenceSkills: 0
    )
}

// MARK: - Athlete Quick Statistics

/// Quick stats summary for an athlete
struct AthleteQuickStats {
    let totalAttempts: Int
    let hitRate: Double
    let averageDeduction: Double
    let recentForm: RecentFormStatus
    
    var hitRatePercentage: String {
        "\(Int(hitRate * 100))%"
    }
    
    var formattedDeduction: String {
        String(format: "%.2f", averageDeduction)
    }
    
    static let empty = AthleteQuickStats(
        totalAttempts: 0,
        hitRate: 0.0,
        averageDeduction: 0.0,
        recentForm: .needsImprovement
    )
}

// MARK: - Top Skill Performance

/// Top skill performance data
struct TopSkillPerformance: Identifiable {
    let id = UUID()
    let skillName: String
    let attempts: Int
    let hits: Int
    let hitRate: Double
    
    var hitRatePercentage: String {
        "\(Int(hitRate * 100))%"
    }
}
