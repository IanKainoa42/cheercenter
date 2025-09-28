import Foundation

/// Represents skill counts for a category across difficulty levels
struct CategorySkillCount: Identifiable {
    let id = UUID()
    let categoryName: String
    var levelAppropriate: Int
    var advanced: Int
    var elite: Int
    
    /// Total count across all difficulty levels
    var total: Int {
        return levelAppropriate + advanced + elite
    }
    
    /// Check if category has any skills
    var hasSkills: Bool {
        return total > 0
    }
}
