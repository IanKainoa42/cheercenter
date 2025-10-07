import Foundation

/// Represents skill instance counts for a category across difficulty levels
/// 
/// Each count represents the actual contributing skill instances:
/// - Individual skills: number of athletes assigned
/// - Group skills: number of stunt groups assigned
/// - Multi-attempt skills: total instances across all attempts
struct CategorySkillCount: Identifiable {
    let id = UUID()
    let categoryName: String
    var levelAppropriate: Int
    var advanced: Int
    var elite: Int
    
    /// Total skill instance count across all difficulty levels
    var total: Int {
        return levelAppropriate + advanced + elite
    }
    
    /// Check if category has any skill instances
    var hasSkills: Bool {
        return total > 0
    }
}
