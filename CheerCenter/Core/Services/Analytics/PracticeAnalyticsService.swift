/// A service dedicated to calculating practice analytics from session data.
struct PracticeAnalyticsService {
    /// Asynchronously calculates analytics for a given set of practice sessions.
    /// - Parameter sessions: An array of `PracticeSession` objects.
    /// - Returns: A tuple containing totals, top skill issues, and athlete loads, or `nil` if calculation fails or is cancelled.
    static func calculateAnalytics(for sessions: [PracticeSession]) async -> (
        totals: PracticeAnalytics.Totals,
        topSkillIssues: [PracticeAnalytics.SkillSummary],
        athleteLoads: [PracticeAnalytics.AthleteSummary]
    )? {
        guard !Task.isCancelled else {
            AppLogger.info("PracticeAnalyticsService: Calculation cancelled for \(sessions.count) session(s)", category: .analytics)
            return nil
        }

        // Flatten all performance records from all sessions.
        let allRecords = sessions.flatMap { $0.performanceRecords() }

        // Calculate each part of the analytics.
        let totals = PracticeAnalytics.totals(for: allRecords)
        let skillIssues = PracticeAnalytics.summariesBySkill(for: allRecords)
        let athleteLoads = PracticeAnalytics.summariesByAthlete(for: allRecords)

        return (totals, skillIssues, athleteLoads)
    }
}
