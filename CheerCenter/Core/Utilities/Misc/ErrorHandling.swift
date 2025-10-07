import Foundation
import CoreData

// MARK: - App Error Types
enum CheerCenterError: LocalizedError, Equatable {
    case coreDataError(String)
    case networkError(String)
    case validationError(String)
    case businessLogicError(String)
    case unknownError(String)
    
    var errorDescription: String? {
        switch self {
        case .coreDataError(let message):
            return "Data Error: \(message)"
        case .networkError(let message):
            return "Network Error: \(message)"
        case .validationError(let message):
            return "Validation Error: \(message)"
        case .businessLogicError(let message):
            return "Business Logic Error: \(message)"
        case .unknownError(let message):
            return "Unknown Error: \(message)"
        }
    }
    
    var recoverySuggestion: String? {
        switch self {
        case .coreDataError:
            return "Please try again or contact support if the problem persists."
        case .networkError:
            return "Please check your internet connection and try again."
        case .validationError:
            return "Please check your input and try again."
        case .businessLogicError:
            return "This operation cannot be completed. Please check your data."
        case .unknownError:
            return "An unexpected error occurred. Please try again."
        }
    }
}

// MARK: - Error Handling Protocol
protocol ErrorHandling {
    func handleError(_ error: Error) -> ErrorHandlingResult
}

struct ErrorHandlingResult {
    let shouldRetry: Bool
    let userMessage: String
    let technicalMessage: String?
    let recoveryAction: RecoveryAction?
}

enum RecoveryAction {
    case retry
    case refresh
    case navigateBack
    case showSettings
    case contactSupport
    case custom(() -> Void)
}

// MARK: - Default Error Handler
class DefaultErrorHandler: ErrorHandling {
    func handleError(_ error: Error) -> ErrorHandlingResult {
        switch error {
        case let cheerCenterError as CheerCenterError:
            return handleCheerCenterError(cheerCenterError)
        case let nsError as NSError:
            return handleNSError(nsError)
        default:
            return ErrorHandlingResult(
                shouldRetry: false,
                userMessage: "An unexpected error occurred",
                technicalMessage: error.localizedDescription,
                recoveryAction: .contactSupport
            )
        }
    }
    
    private func handleCheerCenterError(_ error: CheerCenterError) -> ErrorHandlingResult {
        switch error {
        case .coreDataError(let message):
            return ErrorHandlingResult(
                shouldRetry: true,
                userMessage: "There was a problem saving your data",
                technicalMessage: message,
                recoveryAction: .retry
            )
        case .networkError(let message):
            return ErrorHandlingResult(
                shouldRetry: true,
                userMessage: "Network connection issue",
                technicalMessage: message,
                recoveryAction: .retry
            )
        case .validationError(let message):
            return ErrorHandlingResult(
                shouldRetry: false,
                userMessage: message,
                technicalMessage: nil,
                recoveryAction: nil
            )
        case .businessLogicError(let message):
            return ErrorHandlingResult(
                shouldRetry: false,
                userMessage: message,
                technicalMessage: nil,
                recoveryAction: .navigateBack
            )
        case .unknownError(let message):
            return ErrorHandlingResult(
                shouldRetry: false,
                userMessage: "An unexpected error occurred",
                technicalMessage: message,
                recoveryAction: .contactSupport
            )
        }
    }
    
    private func handleNSError(_ error: NSError) -> ErrorHandlingResult {
        switch error.domain {
        case NSCocoaErrorDomain:
            return handleCoreDataError(error)
        case NSURLErrorDomain:
            return handleNetworkError(error)
        default:
            return ErrorHandlingResult(
                shouldRetry: false,
                userMessage: "An error occurred",
                technicalMessage: error.localizedDescription,
                recoveryAction: .contactSupport
            )
        }
    }
    
    private func handleCoreDataError(_ error: NSError) -> ErrorHandlingResult {
        switch error.code {
        case NSManagedObjectContextLockingError:
            return ErrorHandlingResult(
                shouldRetry: true,
                userMessage: "Data is being updated by another process",
                technicalMessage: error.localizedDescription,
                recoveryAction: .retry
            )
        case NSValidationErrorMinimum, NSValidationErrorMaximum:
            return ErrorHandlingResult(
                shouldRetry: false,
                userMessage: "Invalid data provided",
                technicalMessage: error.localizedDescription,
                recoveryAction: nil
            )
        default:
            return ErrorHandlingResult(
                shouldRetry: true,
                userMessage: "Data operation failed",
                technicalMessage: error.localizedDescription,
                recoveryAction: .retry
            )
        }
    }
    
    private func handleNetworkError(_ error: NSError) -> ErrorHandlingResult {
        switch error.code {
        case NSURLErrorNotConnectedToInternet:
            return ErrorHandlingResult(
                shouldRetry: true,
                userMessage: "No internet connection",
                technicalMessage: nil,
                recoveryAction: .retry
            )
        case NSURLErrorTimedOut:
            return ErrorHandlingResult(
                shouldRetry: true,
                userMessage: "Request timed out",
                technicalMessage: nil,
                recoveryAction: .retry
            )
        default:
            return ErrorHandlingResult(
                shouldRetry: true,
                userMessage: "Network error occurred",
                technicalMessage: error.localizedDescription,
                recoveryAction: .retry
            )
        }
    }
}

// MARK: - Error Logging Protocol
protocol ErrorLogging {
    func logError(_ error: Error, context: String?, additionalInfo: [String: Any]?)
}

class DefaultErrorLogger: ErrorLogging {
    func logError(_ error: Error, context: String?, additionalInfo: [String: Any]?) {
        let timestamp = DateFormatter.iso8601.string(from: Date())
        let contextString = context ?? "Unknown"
        let additionalInfoString = additionalInfo?.map { "\($0.key): \($0.value)" }.joined(separator: ", ") ?? "None"
        
        print("🚨 ERROR [\(timestamp)] Context: \(contextString)")
        print("   Error: \(error.localizedDescription)")
        print("   Additional Info: \(additionalInfoString)")
        
        // In a production app, you would send this to a logging service like Crashlytics
        // Crashlytics.crashlytics().record(error: error)
    }
}

// MARK: - Result Extensions
extension Result {
    func mapError<T: Error>(_ transform: (Failure) -> T) -> Result<Success, T> {
        switch self {
        case .success(let value):
            return .success(value)
        case .failure(let error):
            return .failure(transform(error))
        }
    }
    
    func flatMapError<T: Error>(_ transform: (Failure) -> Result<Success, T>) -> Result<Success, T> {
        switch self {
        case .success(let value):
            return .success(value)
        case .failure(let error):
            return transform(error)
        }
    }
}

// MARK: - DateFormatter Extension
extension DateFormatter {
    static let iso8601: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSSZ"
        formatter.timeZone = TimeZone(abbreviation: "UTC")
        return formatter
    }()
}

// MARK: - Async Error Handling
extension Task where Failure == Error {
    static func catching<T>(
        priority: TaskPriority? = nil,
        operation: @escaping () async throws -> T
    ) -> Task<T, Error> {
        return Task<T, Error>(priority: priority) {
            do {
                return try await operation()
            } catch {
                // Log the error before rethrowing
                DefaultErrorLogger().logError(error, context: "Task.catching", additionalInfo: nil)
                throw error
            }
        }
    }
}
