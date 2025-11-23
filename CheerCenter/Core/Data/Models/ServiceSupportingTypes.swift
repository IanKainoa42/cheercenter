import CoreData
import Foundation

// MARK: - Service Supporting Types

/// Represents an athlete's ranking within a team based on performance metrics
public struct AthleteRanking: Identifiable {
    public let id = UUID()
    public let athlete: Athlete
    public let rank: Int
    public let metric: String
    public let value: Double
}

/// Represents a compliance issue found during routine validation
public struct ComplianceIssue: Identifiable {
    public let id = UUID()
    public let issue: String
    public let severity: ComplianceSeverity
    public let suggestion: String
}

/// Severity levels for compliance issues
public enum ComplianceSeverity {
    case low
    case medium
    case high
    case critical
}
