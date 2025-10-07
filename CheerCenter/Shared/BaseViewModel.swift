//
//  BaseViewModel.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//
import CoreData
import Foundation
import SwiftUI

/// Base protocol for ViewModels with common loading and error handling patterns
@MainActor
protocol BaseViewModel: ObservableObject {
    var isLoading: Bool { get set }
    var errorMessage: String? { get set }
    
    func clearError()
    func setLoading(_ loading: Bool)
    func setError(_ message: String)
}

/// Default implementation of BaseViewModel
extension BaseViewModel {
    func clearError() {
        errorMessage = nil
    }
    
    func setLoading(_ loading: Bool) {
        isLoading = loading
        if loading {
            clearError()
        }
    }
    
    func setError(_ message: String) {
        errorMessage = message
        isLoading = false
    }
}

/// Base ViewModel class that provides common functionality
@MainActor
class BaseViewModelImpl: ObservableObject, BaseViewModel {
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    let coreDataService: BaseCoreDataService
    
    init(coreDataService: BaseCoreDataService? = nil) {
        self.coreDataService = coreDataService ?? BaseCoreDataService()
    }
    
    // MARK: - Common Operations
    
    /// Perform an operation with loading state management
    func performOperation<T>(
        operation: @escaping () async throws -> T,
        onSuccess: @escaping (T) -> Void = { _ in },
        onError: @escaping (Error) -> Void = { _ in }
    ) async {
        setLoading(true)
        
        do {
            let result = try await operation()
            onSuccess(result)
        } catch {
            setError("Operation failed: \(error.localizedDescription)")
            onError(error)
        }
    }
    
    /// Execute an async operation with automatic loading state management and error handling
    /// This eliminates the boilerplate of manual setLoading/setError calls
    func withLoading<T>(
        operation: @escaping () async throws -> T,
        onSuccess: @escaping (T) -> Void = { _ in },
        onError: @escaping (Error) -> Void = { _ in }
    ) async {
        setLoading(true)
        
        do {
            let result = try await operation()
            await MainActor.run {
                self.setLoading(false)
                onSuccess(result)
            }
        } catch {
            await MainActor.run {
                self.setError("Operation failed: \(error.localizedDescription)")
                onError(error)
            }
        }
    }
    
    /// Execute an async operation with automatic loading state management and error handling
    /// Returns the result directly, useful for operations that need to return values
    func withLoading<T>(
        operation: @escaping () async throws -> T
    ) async -> T? {
        setLoading(true)
        
        do {
            let result = try await operation()
            await MainActor.run {
                self.setLoading(false)
            }
            return result
        } catch {
            await MainActor.run {
                self.setError("Operation failed: \(error.localizedDescription)")
            }
            return nil
        }
    }
    
    /// Execute an async operation with automatic loading state management and custom error handling
    /// Allows custom error messages while still managing loading state
    func withLoading<T>(
        operation: @escaping () async throws -> T,
        errorMessage: @escaping (Error) -> String = { "Operation failed: \($0.localizedDescription)" },
        onSuccess: @escaping (T) -> Void = { _ in },
        onError: @escaping (Error) -> Void = { _ in }
    ) async {
        setLoading(true)
        
        do {
            let result = try await operation()
            await MainActor.run {
                self.setLoading(false)
                onSuccess(result)
            }
        } catch {
            await MainActor.run {
                self.setError(errorMessage(error))
                onError(error)
            }
        }
    }
    
    /// Perform a Core Data operation with error handling
    func performCoreDataOperation<T>(
        operation: @escaping (NSManagedObjectContext) throws -> T,
        onSuccess: @escaping (T) -> Void = { _ in },
        onError: @escaping (Error) -> Void = { _ in }
    ) async {
        setLoading(true)
        
        do {
            let result = try await coreDataService.performInBackground(operation: operation)
            onSuccess(result)
        } catch {
            setError("Database operation failed: \(error.localizedDescription)")
            onError(error)
        }
    }
    
    /// Perform a Core Data operation and save
    func performCoreDataOperationAndSave<T>(
        operation: @escaping (NSManagedObjectContext) throws -> T,
        onSuccess: @escaping (T) -> Void = { _ in },
        onError: @escaping (Error) -> Void = { _ in }
    ) async {
        setLoading(true)
        
        do {
            let result = try await coreDataService.performInBackgroundAndSave(operation: operation)
            onSuccess(result)
        } catch {
            setError("Database operation failed: \(error.localizedDescription)")
            onError(error)
        }
    }
    
    /// Reset form state
    func resetForm() {
        clearError()
        setLoading(false)
    }
}

// MARK: - Common Validation Patterns

extension BaseViewModelImpl {
    /// Validate that a string is not empty
    func validateNotEmpty(_ value: String, fieldName: String) -> String? {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "\(fieldName) cannot be empty" : nil
    }
    
    /// Validate that a value is not nil
    func validateNotNil<T>(_ value: T?, fieldName: String) -> String? {
        value == nil ? "\(fieldName) is required" : nil
    }
    
    /// Validate that a team is selected
    func validateTeamSelected(_ team: Team?) -> String? {
        validateNotNil(team, fieldName: "Team")
    }
}

// MARK: - Common UI State Management

extension BaseViewModelImpl {
    /// Show loading state
    func showLoading() {
        setLoading(true)
    }
    
    /// Hide loading state
    func hideLoading() {
        setLoading(false)
    }
    
    /// Show error with message
    func showError(_ message: String) {
        setError(message)
    }
    
    /// Show success (clear error and loading)
    func showSuccess() {
        clearError()
        hideLoading()
    }
}
