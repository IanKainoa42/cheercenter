import Foundation

enum MistakeType: String, CaseIterable, Sendable {
    case bobble
    case fall
    case majorFall
}

struct HitRateCalculator {

    struct MistakeEntry: Sendable {
        let sectionName: String
        let skillName: String
        let mistakeType: MistakeType
    }

    /// Hit rate = (totalSlots - mistakeCount) / totalSlots
    static func hitRate(totalSkillSlots: Int, mistakes: [MistakeEntry]) -> Double {
        guard totalSkillSlots > 0 else { return 0 }
        let hits = max(0, totalSkillSlots - mistakes.count)
        return Double(hits) / Double(totalSkillSlots)
    }

    /// Hit rates broken down by section name
    static func hitRatesBySection(
        sectionSlots: [String: Int],
        mistakes: [MistakeEntry]
    ) -> [String: Double] {
        let mistakesBySection = Dictionary(grouping: mistakes) { $0.sectionName }
        var rates: [String: Double] = [:]
        for (section, slots) in sectionSlots {
            let sectionMistakes = mistakesBySection[section]?.count ?? 0
            rates[section] = slots > 0 ? Double(max(0, slots - sectionMistakes)) / Double(slots) : 0
        }
        return rates
    }
}
