import Foundation

// MARK: - Team Quantity Thresholds

/// Tumbling participation thresholds based on team size
struct TumblingQuantity {
    let majority: Int
    let most: Int
    let max: Int
}

/// Building participation thresholds based on team size
struct BuildingQuantity {
    let majority: Int
    let most: Int
    let max: Int
}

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
    case two = 3.5    // MOST performs 2 different level skills
    case three = 4.0  // MOST performs 3 different level skills
    case four = 4.5   // MOST performs 4 different level skills
}

/// Toss difficulty scores
enum TossDifficultyScore: Double, CaseIterable {
    case none = 1.0         // Doesn't meet requirements (minimum score)
    case anywhere = 1.5     // MAJORITY performs level toss anywhere in routine
    case sameSection = 2.0  // MAJORITY performs level toss in same section
}

/// Jump difficulty scores
enum JumpDifficultyScore: Double, CaseIterable {
    case none = 0.0      // Doesn't meet requirements
    case one = 1.0       // 1 unique jump type
    case twoOrMore = 1.5 // 2 or more unique jump types
    case max = 2.0       // MAX performs required advanced jump combinations
}

// MARK: - Skill Tiers

/// Skill difficulty tiers
public enum SkillTier: String, CaseIterable {
    case level = "Level"
    case advanced = "Advanced"
    case elite = "Elite"
    
    public var isAdvancedOrElite: Bool {
        self == .advanced || self == .elite
    }
    
    /// Convert difficulty string to SkillTier
    public static func from(difficulty: String) -> SkillTier {
        switch difficulty.lowercased() {
        case "level":
            return .level
        case "advanced":
            return .advanced
        case "elite":
            return .elite
        default:
            return .level // Default fallback
        }
    }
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

// MARK: - Threshold Calculation Functions

struct ScoringRules {
    /// Calculate standing tumbling participation thresholds based on team size
    static func standingTumblingThresholds(teamSize n: Int) -> TumblingQuantity {
    switch n {
    case 5...11:   return TumblingQuantity(majority: 5, most: 6, max: 10)
    case 12...17:  return TumblingQuantity(majority: 6, most: 7, max: 12)
    case 18...22:  return TumblingQuantity(majority: 9, most: 10, max: 18)
    case 23...30:  return TumblingQuantity(majority: 11, most: 12, max: 22)
    case 31...38:  return TumblingQuantity(majority: 15, most: 16, max: 30)
    default:
        if n < 5 { return TumblingQuantity(majority: 3, most: 4, max: n) }
        return TumblingQuantity(
            majority: Int(Double(n) * 0.5).clamped(to: 1...n),
            most: Int(Double(n) * 0.6).clamped(to: 1...n),
            max: n
        )
    }
    }
    
    /// Calculate building participation thresholds based on team size
    static func buildingQuantityThresholds(teamSize n: Int) -> BuildingQuantity {
    switch n {
    case 5...11:   return BuildingQuantity(majority: 1, most: 2, max: 3)
    case 12...17:  return BuildingQuantity(majority: 2, most: 3, max: 4)
    case 18...22:  return BuildingQuantity(majority: 3, most: 4, max: 5)
    case 23...30:  return BuildingQuantity(majority: 4, most: 5, max: 6)
    case 31...38:  return BuildingQuantity(majority: 5, most: 6, max: 7)
    default:
        if n < 5 { return BuildingQuantity(majority: 1, most: 1, max: 1) }
        // For teams larger than 38, use proportional scaling
        return BuildingQuantity(
            majority: Int(Double(n) * 0.13).clamped(to: 1...n),
            most: Int(Double(n) * 0.16).clamped(to: 1...n),
            max: Int(Double(n) * 0.18).clamped(to: 1...n)
        )
    }
    }
    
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
