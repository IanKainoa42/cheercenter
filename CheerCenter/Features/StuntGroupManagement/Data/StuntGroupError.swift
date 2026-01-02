import Foundation

enum StuntGroupError: LocalizedError {
    case noTeamSelected
    case validationFailed(String)
    case coreDataError(Error)
    case objectNotFound(String)
    case creationFailed(Error)
    case updateFailed(Error)

    var errorDescription: String? {
        switch self {
        case .noTeamSelected:
            return "No team selected for stunt group"
        case .validationFailed(let message):
            return message
        case .coreDataError(let error):
            return "Database error: \(error.localizedDescription)"
        case .objectNotFound(let objectType):
            return "Failed to find \(objectType) in the database. It may have been deleted."
        case .creationFailed(let underlyingError):
            return "Failed to create stunt group: \(underlyingError.localizedDescription)"
        case .updateFailed(let underlyingError):
            return "Failed to update stunt group: \(underlyingError.localizedDescription)"
        }
    }
}
