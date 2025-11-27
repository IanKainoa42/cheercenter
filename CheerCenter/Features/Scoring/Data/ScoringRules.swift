import Foundation

// MARK: - Difficulty Scores

/// Difficulty scores for standing tumbling
enum DifficultyScore: Double, CaseIterable {
    case base = 1.5
    case low = 2.0
    case mid = 2.5
    case high = 3.0
}

/// Stunt difficulty scores
enum StuntDifficultyScore: Double, CaseIterable {
    case two = 3.5  // MOST performs 2 different level skills
    case three = 4.0  // MOST performs 3 different level skills
    case four = 4.5  // MOST performs 4 different level skills
}

/// Toss difficulty scores
enum TossDifficultyScore: Double, CaseIterable {
    case none = 1.0  // Doesn't meet requirements (minimum score)
    case anywhere = 1.5  // MAJORITY performs level toss anywhere in routine
    case sameSection = 2.0  // MAJORITY performs level toss in same section
}

/// Jump difficulty scores
enum JumpDifficultyScore: Double, CaseIterable {
    case none = 0.0  // Doesn't meet requirements
    case one = 1.0  // 1 unique jump type
    case twoOrMore = 1.5  // 2 or more unique jump types
    case max = 2.0  // MAX performs required advanced jump combinations
}

// MARK: - Participation Bands

/// Participation bands for scoring
enum ParticipationBand {
    case majority
    case most
    case max
}

// MARK: - DoD Band Key

/// Key for DoD point mapping
struct DoDBandKey: Hashable {
    let passNumber: Int  // 1 or 2
    let tier: SkillTier
    let band: ParticipationBand
}

struct ScoringRules {
    /// DoD point mapping based on official rubric for standing tumbling
    static let standingDoDPoints: [DoDBandKey: Double] = [
        // Pass 1 (MAJORITY)
        DoDBandKey(passNumber: 1, tier: .level, band: .majority): 0.2,
        DoDBandKey(passNumber: 1, tier: .advanced, band: .majority): 0.4,
        DoDBandKey(passNumber: 1, tier: .elite, band: .majority): 0.4,

        // Pass 2 (MOST)
        DoDBandKey(passNumber: 2, tier: .advanced, band: .most): 0.4,
        DoDBandKey(passNumber: 2, tier: .elite, band: .most): 0.6,
    ]

    /// Determine if a section is a pyramid section
    static func isPyramidSection(_ sectionName: String?) -> Bool {
        guard let sectionName = sectionName else { return false }
        return sectionName.lowercased().contains("pyramid")
    }
}

// MARK: - Utility Extensions

extension Comparable {
    func clamped(to range: ClosedRange<Self>) -> Self {
        min(max(self, range.lowerBound), range.upperBound)
    }
}
