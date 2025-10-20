import Foundation

// MARK: - Standing Tumbling Calculations

struct StandingTumblingCalculations {
    /// Calculate standing tumbling difficulty score
    static func standingTumblingDifficulty(teamSize: Int, countAttemptingLevelPass: Int) -> DifficultyScore {
        let thresholds = ScoringRules.standingTumblingThresholds(teamSize: teamSize)
        
        if countAttemptingLevelPass >= thresholds.most {
            return .high  // 3.0
        } else if countAttemptingLevelPass >= thresholds.majority {
            return .mid   // 2.5
        } else {
            return .base  // 1.5
        }
    }
    
    /// Determine participation band for given count
    static func participationBand(for participants: Int, thresholds: TumblingQuantity) -> ParticipationBand? {
        if participants >= thresholds.max { return .max }
        if participants >= thresholds.most { return .most }
        if participants >= thresholds.majority { return .majority }
        return nil
    }

    /// Calculate standing tumbling degree of difficulty
    static func standingDoD(teamSize: Int, passes: [StandingPass]) -> Double {
        let thresholds = ScoringRules.standingTumblingThresholds(teamSize: teamSize)
        
        // Group passes by skill ID and find best participation for each
        let bestBySkill = Dictionary(grouping: passes, by: { $0.skillId })
            .compactMapValues { (group: [StandingPass]) -> StandingPass? in
                group.max(by: { a, b in
                    let bandA = Self.participationBand(for: a.participants, thresholds: thresholds)
                    let bandB = Self.participationBand(for: b.participants, thresholds: thresholds)
                    
                    func bandRank(_ band: ParticipationBand?) -> Int {
                        switch band {
                        case .max: return 3
                        case .most: return 2
                        case .majority: return 1
                        case .none: return 0
                        }
                    }
                    
                    return bandRank(bandA) < bandRank(bandB)
                })
            }
        
        var totalDoD = 0.0
        
        // Check majority passes
        let majorityPasses = bestBySkill.values.filter { pass in
            Self.participationBand(for: pass.participants, thresholds: thresholds) == .majority
        }
        
        if majorityPasses.count >= 2 {
            totalDoD += 0.5
        }
        
        // Check most passes
        let mostPasses = bestBySkill.values.filter { pass in
            Self.participationBand(for: pass.participants, thresholds: thresholds) == .most
        }
        
        if mostPasses.count >= 2 {
            totalDoD += 0.5
        }
        
        // Check max passes
        let maxPasses = bestBySkill.values.filter { pass in
            Self.participationBand(for: pass.participants, thresholds: thresholds) == .max
        }
        
        if maxPasses.count >= 1 {
            totalDoD += 0.5
        }
        
        return min(totalDoD, 1.5) // Cap at 1.5
    }

    /// Calculate complete standing tumbling score
    static func calculateStandingTumblingScore(passes: [StandingPass], teamSize: Int) -> CategoryScore {
        let countAttemptingLevelPass = passes.filter { $0.isLevelAppropriate }.count
        let difficultyScore = Self.standingTumblingDifficulty(teamSize: teamSize, countAttemptingLevelPass: countAttemptingLevelPass)
        let difficulty = difficultyScore.rawValue
        let degreeOfDifficulty = Self.standingDoD(teamSize: teamSize, passes: passes)
        
        return CategoryScore(
            difficulty: difficulty,
            degreeOfDifficulty: degreeOfDifficulty,
            maxDifficulty: ScoringConstants.maxStandingDifficulty,
            maxDegreeOfDifficulty: 1.5
        )
    }
}