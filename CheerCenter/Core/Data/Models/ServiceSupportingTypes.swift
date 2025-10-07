import Foundation
import CoreData

// MARK: - Service Supporting Types

/// Represents an athlete's ranking within a team based on performance metrics
struct AthleteRanking: Identifiable {
    let id = UUID()
    let athlete: Athlete
    let rank: Int
    let metric: String
    let value: Double
}

/// Represents a compliance issue found during routine validation
struct ComplianceIssue: Identifiable {
    let id = UUID()
    let issue: String
    let severity: ComplianceSeverity
    let suggestion: String
}

/// Severity levels for compliance issues
enum ComplianceSeverity {
    case low
    case medium
    case high
    case critical
}
