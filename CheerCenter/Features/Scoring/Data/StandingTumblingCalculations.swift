import Foundation

// MARK: - Standing Tumbling Calculations

struct StandingTumblingCalculations {
    /// Calculate standing tumbling difficulty score
    /// Based on maximum participant count performing level appropriate skills
    static func standingTumblingDifficulty(teamSize: Int, maxLevelAppropriateParticipants: Int)
        -> DifficultyScore
    {
        guard let thresholds = UnitedTumblingRubric.row(forAthleteCount: teamSize) else {
            return .low  // Default if team size is out of range
        }

        if maxLevelAppropriateParticipants >= thresholds.most {
            return .high  // 3.0 - MOST performs Level Appropriate Skill
        } else if maxLevelAppropriateParticipants >= thresholds.majority {
            return .mid  // 2.5 - MAJORITY performs Level Appropriate Skills
        } else {
            return .low  // 2.0 - Less than MAJORITY performs Level Appropriate skills
        }
    }

    /// Determine participation band for given count
    static func participationBand(
        for participants: Int, thresholds: UnitedTumblingRubric.QuantityRow
    ) -> ParticipationBand? {
        if participants >= thresholds.max { return .max }
        if participants >= thresholds.most { return .most }
        if participants >= thresholds.majority { return .majority }
        return nil
    }

    /// Calculate standing tumbling degree of difficulty
    /// Skill A: MAJORITY performs Level Appropriate = 0.2 OR Advanced/Elite = 0.4
    /// Skill B: MOST performs Advanced = 0.4 OR Elite = 0.6
    /// Maximum total: 1.0 point
    static func standingDoD(teamSize: Int, passes: [StandingPass]) -> Double {
        guard let thresholds = UnitedTumblingRubric.row(forAthleteCount: teamSize) else {
            return 0.0
        }

        // Group passes by skill ID and find best participation for each skill
        let bestBySkill = Dictionary(grouping: passes) { $0.skillId }
            .compactMapValues { (group: [StandingPass]) -> StandingPass? in
                group.max { a, b in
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
                }
            }

        var skillAScore = 0.0
        var skillBScore = 0.0

        // Skill A: Find best skill where MAJORITY performs it
        let majorityPasses = bestBySkill.values.filter { pass in
            Self.participationBand(for: pass.participants, thresholds: thresholds) == .majority
        }

        if let bestMajorityPass = majorityPasses.max(by: { a, b in
            // Prefer Advanced/Elite over Level Appropriate for higher score
            if a.tier == .level && (b.tier == .advanced || b.tier == .elite) {
                return true
            }
            if (a.tier == .advanced || a.tier == .elite) && b.tier == .level {
                return false
            }
            // If same tier, prefer higher participation
            return a.participants < b.participants
        }) {
            // Skill A scoring: Level Appropriate = 0.2, Advanced/Elite = 0.4
            if bestMajorityPass.tier == .level {
                skillAScore = 0.2
            } else if bestMajorityPass.tier == .advanced || bestMajorityPass.tier == .elite {
                skillAScore = 0.4
            }
        }

        // Skill B: Find best skill where MOST performs it (must be Advanced or Elite)
        let mostPasses = bestBySkill.values.filter { pass in
            Self.participationBand(for: pass.participants, thresholds: thresholds) == .most
                && (pass.tier == .advanced || pass.tier == .elite)
        }

        if let bestMostPass = mostPasses.max(by: { a, b in
            // Prefer Elite over Advanced for higher score
            if a.tier == .advanced && b.tier == .elite {
                return true
            }
            if a.tier == .elite && b.tier == .advanced {
                return false
            }
            // If same tier, prefer higher participation
            return a.participants < b.participants
        }) {
            // Skill B scoring: Advanced = 0.4, Elite = 0.6
            if bestMostPass.tier == .advanced {
                skillBScore = 0.4
            } else if bestMostPass.tier == .elite {
                skillBScore = 0.6
            }
        }

        let totalDoD = skillAScore + skillBScore
        return min(totalDoD, 1.0)  // Cap at 1.0
    }

    /// Calculate complete standing tumbling score
    static func calculateStandingTumblingScore(passes: [StandingPass], teamSize: Int)
        -> CategoryScore
    {
        // Find maximum participant count among level appropriate skills
        let levelAppropriatePasses = passes.filter { $0.isLevelAppropriate }
        let maxLevelAppropriateParticipants =
            levelAppropriatePasses.map { $0.participants }.max() ?? 0

        let difficultyScore = Self.standingTumblingDifficulty(
            teamSize: teamSize,
            maxLevelAppropriateParticipants: maxLevelAppropriateParticipants
        )
        let difficulty = difficultyScore.rawValue
        let degreeOfDifficulty = Self.standingDoD(teamSize: teamSize, passes: passes)

        return CategoryScore(
            difficulty: difficulty,
            degreeOfDifficulty: degreeOfDifficulty,
            maxParticipationBonus: 0.0,
            maxDifficulty: ScoringConstants.maxStandingDifficulty,
            maxDegreeOfDifficulty: 1.0,  // Updated from 1.5 to 1.0
            maxParticipationBonusPossible: 0.0
        )
    }
}
