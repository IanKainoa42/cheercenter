import CoreData
import Foundation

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
        let contextString = context ?? "Unknown"

        #if DEBUG
            let additionalInfoString =
                additionalInfo?.map { "\($0.key): \($0.value)" }.joined(separator: ", ") ?? "None"
        #else
            // PII SAFETY: In Release, redact values to prevent PII leakage in logs.
            let additionalInfoString =
                additionalInfo?.map { "\($0.key): [Redacted]" }.joined(separator: ", ") ?? "None"
        #endif

        AppLogger.error("Context: \(contextString)")
        AppLogger.error("Error: \(error.localizedDescription)")
        AppLogger.error("Additional Info: \(additionalInfoString)")

        // In a production app, you would send this to a logging service like Crashlytics
        // Crashlytics.crashlytics().record(error: error)
    }
}

// MARK: - Core Data Error Logger
/// Specialized error logger for Core Data errors with detailed validation information
struct CoreDataErrorLogger {
    /// Log a Core Data error with detailed validation information
    /// - Parameters:
    ///   - error: The error to log
    ///   - context: Context string describing where the error occurred
    static func log(_ error: Error, context: String) {
        let nsError = error as NSError

        AppLogger.coreData(
            "\(context): Error occurred - \(error.localizedDescription)", level: .error)
        AppLogger.coreData(
            "\(context): Error domain: \(nsError.domain), code: \(nsError.code)", level: .error)
        // Redacted PII from user info logging
        // AppLogger.coreData("\(context): User info: \(nsError.userInfo)", level: .error)

        // Print detailed validation errors
        if let detailedErrors = nsError.userInfo[NSDetailedErrorsKey] as? [NSError] {
            AppLogger.coreData(
                "\(context): Found \(detailedErrors.count) detailed validation errors:",
                level: .error)
            for (index, detailedError) in detailedErrors.enumerated() {
                AppLogger.coreData("\(context): Error \(index + 1):", level: .error)
                AppLogger.coreData(
                    "\(context):   Description: \(detailedError.localizedDescription)",
                    level: .error)
                AppLogger.coreData(
                    "\(context):   Domain: \(detailedError.domain), Code: \(detailedError.code)",
                    level: .error)

                if let object = detailedError.userInfo[NSValidationObjectErrorKey] {
                    // Redacted object logging to prevent PII leakage
                    // AppLogger.coreData("\(context):   Object: \(object)", level: .error)
                    if let entity = (object as? NSManagedObject)?.entity {
                        AppLogger.coreData(
                            "\(context):   Entity: \(entity.name ?? "unknown")", level: .error)
                    }
                }

                if let key = detailedError.userInfo[NSValidationKeyErrorKey] as? String {
                    AppLogger.coreData("\(context):   Key: \(key)", level: .error)
                }

                if detailedError.userInfo[NSValidationValueErrorKey] != nil {
                    AppLogger.coreData("\(context):   Value: [Redacted]", level: .error)
                }

                // Redacted full userInfo
                // AppLogger.coreData(
                //    "\(context):   Full userInfo: \(detailedError.userInfo)", level: .error)
            }
        } else {
            // Single error
            AppLogger.coreData("\(context): Single error details:", level: .error)

            if let object = nsError.userInfo[NSValidationObjectErrorKey] {
                // Redacted object logging
                // AppLogger.coreData("\(context):   Object: \(object)", level: .error)
                if let entity = (object as? NSManagedObject)?.entity {
                    AppLogger.coreData(
                        "\(context):   Entity: \(entity.name ?? "unknown")", level: .error)
                }
            }

            if let key = nsError.userInfo[NSValidationKeyErrorKey] as? String {
                AppLogger.coreData("\(context):   Key: \(key)", level: .error)
            }

            if nsError.userInfo[NSValidationValueErrorKey] != nil {
                AppLogger.coreData("\(context):   Value: [Redacted]", level: .error)
            }
        }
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

// MARK: - NumberFormatter Extension
extension NumberFormatter {
    /// Cached ordinal number formatter (e.g., 1st, 2nd, 3rd)
    /// Creating NumberFormatter is expensive, so reuse this static instance.
    static let ordinal: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .ordinal
        return formatter
    }()
}

// MARK: - Async Error Handling
extension Task where Failure == Error {
    static func catching<T>(
        priority: TaskPriority? = nil,
        operation: @escaping () async throws -> T
    ) -> Task<T, Error> {
        Task<T, Error>(priority: priority) {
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
