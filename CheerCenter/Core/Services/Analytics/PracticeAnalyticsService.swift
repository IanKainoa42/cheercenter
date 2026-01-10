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
        // In a real implementation, you would have a more complex analytics engine here.
        // For now, we'll simulate the calculation process.

        // This simulates a potentially long-running, cancellable task.
        do {
            try await Task.sleep(nanoseconds: 1_000_000_000)  // 1 second delay
        } catch is CancellationError {
            // Task was cancelled - this is expected behavior
            AppLogger.info("PracticeAnalyticsService: Calculation cancelled for \(sessions.count) session(s)", category: .analytics)
            return nil
        } catch {
            // Unexpected error during sleep (should be rare)
            AppLogger.error("PracticeAnalyticsService: Unexpected error during calculation delay: \(error.localizedDescription)", category: .analytics)
        }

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
