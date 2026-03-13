import Foundation

extension Team {
    /// Number of named athlete profiles currently stored on the team.
    var rosteredAthleteCount: Int {
        athletes?.count ?? 0
    }

    /// Team-wide size configured for quick scoring when a roster is not fully tracked.
    var plannedAthleteCount: Int {
        max(0, Int(configuredAthleteCount))
    }

    /// Effective team size used for scoring and participation thresholds.
    var effectiveAthleteCount: Int {
        max(rosteredAthleteCount, plannedAthleteCount)
    }

    /// Remaining athlete slots before the named roster reaches the configured team size.
    var unfilledAthleteSlots: Int {
        max(0, effectiveAthleteCount - rosteredAthleteCount)
    }
}
