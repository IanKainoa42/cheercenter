//
//  ViewState.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/30/25.
//

import Combine
import SwiftUI

/// An observable object to manage the loading and error states of a view or view model.
@MainActor
public class ViewState: ObservableObject {
    @Published var isLoading = false
    @Published var error: Error?
    @Published var showingError = false

    /// Sets the loading state. When loading begins, any existing error is cleared.
    /// - Parameter loading: A boolean indicating whether the loading state is active.
    func setLoading(_ loading: Bool) {
        isLoading = loading
        if loading {
            clearError()
        }
    }

    /// Sets the error state. When an error is set, the loading state is deactivated.
    /// - Parameter error: The error to display.
    func setError(_ error: Error) {
        self.error = error
        showingError = true
        isLoading = false
    }

    /// Clears the current error message.
    func clearError() {
        error = nil
        showingError = false
    }
}
