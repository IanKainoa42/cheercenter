import CoreData
import Foundation
import SwiftUI

/// Service responsible for athlete analytics and performance analysis
@MainActor
class AthleteManagementAnalyticsService: ObservableObject {
    @Published var showingAnalytics = false
    @Published var selectedAthleteForAnalytics: Athlete?
    
    func showAnalytics(for athlete: Athlete) {
        selectedAthleteForAnalytics = athlete
        showingAnalytics = true
    }
    
    func clearAnalyticsSelection() {
        selectedAthleteForAnalytics = nil
        showingAnalytics = false
    }
    
    /// Get quick performance summary for an athlete
    func getPerformanceSummary(for athlete: Athlete) -> AthleteQuickStats {
        return AthleteAnalyticsCalculator.getPerformanceSummary(for: athlete)
    }
    
    /// Get athlete's primary role based on skill assignments
    func getPrimaryRole(for athlete: Athlete, skillAssignments: [SkillAssignment]) -> String {
        return AthleteAnalyticsCalculator.getPrimaryRole(for: athlete, skillAssignments: skillAssignments)
    }
    
    /// Get athlete's top skills by performance
    func getTopPerformingSkills(for athlete: Athlete, limit: Int = 3) -> [TopSkillPerformance] {
        return AthleteAnalyticsCalculator.getTopPerformingSkills(for: athlete, limit: limit)
    }
    
    /// Get skills that need improvement
    func getSkillsNeedingImprovement(for athlete: Athlete, limit: Int = 3) -> [TopSkillPerformance] {
        return AthleteAnalyticsCalculator.getSkillsNeedingImprovement(for: athlete, limit: limit)
    }
}
