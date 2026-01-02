//
//  GlobalUIState.swift
//  CheerCenter
//
//  Created by Ian Richardson on 1/2/26.
//

import Foundation
import Combine

@MainActor
class GlobalUIState: ObservableObject {
    @Published var isLoading = false
    @Published var error: Error?
    @Published var showingError = false

    func dismissError() {
        error = nil
        showingError = false
    }
}
