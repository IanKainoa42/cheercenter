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
    @Published var errorMessage: String?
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
    /// - Parameter message: The error message to display.
    func setError(_ message: String) {
        errorMessage = message
        showingError = true
        isLoading = false
    }

    /// Clears the current error message.
    func clearError() {
        errorMessage = nil
        showingError = false
    }
}
