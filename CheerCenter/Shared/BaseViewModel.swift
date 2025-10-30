
//
//  BaseViewModel.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//
import Foundation
import SwiftUI

/// Base protocol for ViewModels that utilize a shared ViewState for loading and error handling.
@MainActor
protocol BaseViewModel: ObservableObject {
    var viewState: ViewState { get }
}

/// Helper extension for executing async operations with automatic loading state management.
extension BaseViewModel {
    /// Executes an async operation, automatically managing the `isLoading` state of the `ViewState`
    /// and handling any errors by setting the `errorMessage`.
    ///
    /// - Parameters:
    ///   - operation: The asynchronous throwing operation to execute.
    ///   - onSuccess: An optional closure to be called on successful execution.
    ///   - onError: An optional closure to handle any errors.
    func withLoading<T>(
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
                self.viewState.setError("Operation failed: \(error.localizedDescription)")
                onError(error)
            }
        }
    }
}

