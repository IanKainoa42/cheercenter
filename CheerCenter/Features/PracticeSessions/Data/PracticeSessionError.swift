import Foundation

/// Custom error types for practice session operations
enum PracticeSessionError: LocalizedError {
    case saveFailed(String)
    case invalidDeduction(Double)
    case teamContextResolutionFailed
    case routineResolutionFailed
    case sessionContextResolutionFailed

    var errorDescription: String? {
        switch self {
        case .saveFailed(let message):
            return message
        case .invalidDeduction(let value):
            return "Invalid deduction value: \(value). Deduction must be non-negative."
        case .teamContextResolutionFailed:
            return "Unable to resolve team context"
        case .routineResolutionFailed:
            return "Unable to resolve routine for the team"
        case .sessionContextResolutionFailed:
            return "Unable to resolve session context"
        }
    }
}
