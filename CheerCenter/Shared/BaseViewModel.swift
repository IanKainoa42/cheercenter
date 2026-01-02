//
//  BaseViewModel.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//
import Foundation
import SwiftUI

enum ViewModelError: LocalizedError {
    case operationFailed(String, Error)

    var errorDescription: String? {
        switch self {
        case .operationFailed(let operationName, let underlyingError):
            return "Failed to \(operationName): \(underlyingError.localizedDescription)"
        }
    }
}

/// Base protocol for ViewModels that utilize a shared ViewState for loading and error handling.
@MainActor
public protocol BaseViewModel: ObservableObject {
    var viewState: ViewState { get }
}

/// Helper extension for executing async operations with automatic loading state management.
extension BaseViewModel {
    /// Executes an async operation, automatically managing the `isLoading` state of the `ViewState`
    /// and handling any errors by setting the `errorMessage`.
    ///
    /// - Parameters:
    ///   - operationName: Human-readable name of the operation (e.g., "fetch athletes", "save team"). Used in error messages.
    ///   - operation: The asynchronous throwing operation to execute.
    ///   - onSuccess: An optional closure to be called on successful execution.
    ///   - onError: An optional closure to handle any errors.
    func withLoading<T>(
        operationName: String = "perform operation",
        operation: @escaping () async throws -> T,
        onSuccess: @escaping (T) -> Void = { _ in },
        onError: @escaping (Error) -> Void = { _ in }
    ) async {
        viewState.setLoading(true)

        do {
            let result = try await operation()
            await MainActor.run {
                self.viewState.setLoading(false)
                onSuccess(result)
            }
        } catch {
            await MainActor.run {
                self.viewState.setError(ViewModelError.operationFailed(operationName, error))
                onError(error)
            }
        }
    }
}
