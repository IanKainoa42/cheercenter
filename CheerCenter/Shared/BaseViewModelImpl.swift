//
//  BaseViewModelImpl.swift
//  CheerCenter
//
//  Created by Assistant on 10/30/25.
//

import CoreData
import Foundation
import SwiftUI

@MainActor
class BaseViewModelImpl: ObservableObject, BaseViewModel {
    // MARK: - BaseViewModel
    let viewState = ViewState()

    // MARK: - Dependencies
    let coreDataService: BaseCoreDataService

    // MARK: - Init
    init(coreDataService: BaseCoreDataService? = nil) {
        self.coreDataService = coreDataService ?? BaseCoreDataService()
    }

    // MARK: - View State Helpers
    func setLoading(_ loading: Bool) {
        viewState.setLoading(loading)
    }

    func setError(_ message: String) {
        viewState.setError(message)
    }

    func clearError() {
        viewState.clearError()
    }

    // MARK: - Core Data Operation Helper
    /// Performs a background Core Data operation and saves changes if needed.
    /// Calls onSuccess on the main actor with the operation result.
    func performCoreDataOperationAndSave<T>(
        operation: @escaping (NSManagedObjectContext) throws -> T,
        onSuccess: @escaping (T) -> Void = { _ in }
    ) async {
        await withLoading(operation: {
            try await self.coreDataService.performInBackgroundAndSave(operation: operation)
        }, onSuccess: { result in
            onSuccess(result)
        }, onError: { error in
            self.setError("Core Data operation failed: \(error.localizedDescription)")
        })
    }
}


