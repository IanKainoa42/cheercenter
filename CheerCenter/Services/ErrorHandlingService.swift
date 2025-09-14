import Foundation
import SwiftUI

/// Centralized error handling service for the CheerCenter app
@MainActor
class ErrorHandlingService: ObservableObject {
    static let shared = ErrorHandlingService()
    
    @Published var currentError: AppError?
    @Published var showErrorAlert = false
    
    private init() {}
    
    /// Handle an error by setting it as the current error and showing the alert
    func handleError(_ error: AppError) {
        currentError = error
        showErrorAlert = true
    }
    
    /// Handle a generic error by converting it to an AppError
    func handleError(_ error: Error, context: String = "") {
        let appError = AppError.generic(error.localizedDescription, context: context)
        handleError(appError)
    }
    
    /// Clear the current error
    func clearError() {
        currentError = nil
        showErrorAlert = false
    }
    
    /// Show a custom error message
    func showError(title: String, message: String) {
        let appError = AppError.custom(title: title, message: message)
        handleError(appError)
    }
}

/// App-specific error types
enum AppError: LocalizedError, Identifiable {
    case networkError(String)
    case coreDataError(String)
    case validationError(String)
    case fileSystemError(String)
    case generic(String, context: String)
    case custom(title: String, message: String)
    
    var id: String {
        switch self {
        case .networkError(let message):
            return "network_\(message.hashValue)"
        case .coreDataError(let message):
            return "coredata_\(message.hashValue)"
        case .validationError(let message):
            return "validation_\(message.hashValue)"
        case .fileSystemError(let message):
            return "filesystem_\(message.hashValue)"
        case .generic(let message, let context):
            return "generic_\(message.hashValue)_\(context.hashValue)"
        case .custom(let title, let message):
            return "custom_\(title.hashValue)_\(message.hashValue)"
        }
    }
    
    var errorDescription: String? {
        switch self {
        case .networkError(let message):
            return "Network Error: \(message)"
        case .coreDataError(let message):
            return "Database Error: \(message)"
        case .validationError(let message):
            return "Validation Error: \(message)"
        case .fileSystemError(let message):
            return "File System Error: \(message)"
        case .generic(let message, let context):
            return context.isEmpty ? message : "\(context): \(message)"
        case .custom(_, let message):
            return message
        }
    }
    
    var failureReason: String? {
        switch self {
        case .networkError:
            return "Please check your internet connection and try again."
        case .coreDataError:
            return "There was a problem accessing the database. Please restart the app."
        case .validationError:
            return "Please check your input and try again."
        case .fileSystemError:
            return "There was a problem accessing files. Please check permissions."
        case .generic:
            return "An unexpected error occurred. Please try again."
        case .custom:
            return nil
        }
    }
    
    var recoverySuggestion: String? {
        switch self {
        case .networkError:
            return "Check your internet connection and try again."
        case .coreDataError:
            return "Try restarting the app. If the problem persists, contact support."
        case .validationError:
            return "Please review your input and ensure all required fields are filled correctly."
        case .fileSystemError:
            return "Check that the app has permission to access files and try again."
        case .generic:
            return "Try again in a few moments. If the problem persists, contact support."
        case .custom:
            return nil
        }
    }
    
    var title: String {
        switch self {
        case .networkError:
            return "Connection Error"
        case .coreDataError:
            return "Database Error"
        case .validationError:
            return "Invalid Input"
        case .fileSystemError:
            return "File Access Error"
        case .generic:
            return "Error"
        case .custom(let title, _):
            return title
        }
    }
}

/// Error alert view modifier
struct ErrorAlertModifier: ViewModifier {
    @ObservedObject var errorService: ErrorHandlingService
    
    func body(content: Content) -> some View {
        content
            .alert(
                errorService.currentError?.title ?? "Error",
                isPresented: $errorService.showErrorAlert
            ) {
                Button("OK") {
                    errorService.clearError()
                }
            } message: {
                if let error = errorService.currentError {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(error.errorDescription ?? "Unknown error")
                        
                        if let reason = error.failureReason {
                            Text(reason)
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        
                        if let suggestion = error.recoverySuggestion {
                            Text(suggestion)
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                }
            }
    }
}

/// Extension to easily add error handling to views
extension View {
    func errorHandling() -> some View {
        self.modifier(ErrorAlertModifier(errorService: ErrorHandlingService.shared))
    }
}

/// Validation service for common validation rules
class ValidationService {
    static let shared = ValidationService()
    
    private init() {}
    
    /// Validate team name
    func validateTeamName(_ name: String) -> ValidationResult {
        if name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return .failure("Team name cannot be empty")
        }
        
        if name.count < 2 {
            return .failure("Team name must be at least 2 characters long")
        }
        
        if name.count > 50 {
            return .failure("Team name must be less than 50 characters")
        }
        
        return .success
    }
    
    /// Validate athlete name
    func validateAthleteName(_ name: String) -> ValidationResult {
        if name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return .failure("Athlete name cannot be empty")
        }
        
        if name.count < 2 {
            return .failure("Athlete name must be at least 2 characters long")
        }
        
        if name.count > 100 {
            return .failure("Athlete name must be less than 100 characters")
        }
        
        return .success
    }
    
    /// Validate section name
    func validateSectionName(_ name: String) -> ValidationResult {
        if name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return .failure("Section name cannot be empty")
        }
        
        if name.count > 100 {
            return .failure("Section name must be less than 100 characters")
        }
        
        return .success
    }
    
    /// Validate skill name
    func validateSkillName(_ name: String) -> ValidationResult {
        if name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return .failure("Skill name cannot be empty")
        }
        
        if name.count > 200 {
            return .failure("Skill name must be less than 200 characters")
        }
        
        return .success
    }
    
    /// Validate stunt group name
    func validateStuntGroupName(_ name: String) -> ValidationResult {
        if name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return .failure("Stunt group name cannot be empty")
        }
        
        if name.count > 100 {
            return .failure("Stunt group name must be less than 100 characters")
        }
        
        return .success
    }
    
    /// Validate team level
    func validateTeamLevel(_ level: Int) -> ValidationResult {
        if level < 1 || level > 7 {
            return .failure("Team level must be between 1 and 7")
        }
        
        return .success
    }
}

/// Validation result enum
enum ValidationResult {
    case success
    case failure(String)
    
    var isSuccess: Bool {
        if case .success = self {
            return true
        }
        return false
    }
    
    var errorMessage: String? {
        if case .failure(let message) = self {
            return message
        }
        return nil
    }
}
