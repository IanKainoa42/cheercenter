//
//  PracticeSessionViewModel.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import Combine
import CoreData
import Foundation
import SwiftUI

/// Custom error types for practice session operations
enum PracticeSessionError: LocalizedError {
    case invalidDeduction(Double)
    case teamContextResolutionFailed
    case routineResolutionFailed
    case sessionContextResolutionFailed

    var errorDescription: String? {
        switch self {
        case .invalidDeduction(let value):
            return "Invalid deduction value: \(value). Deduction must be >= 0."
        case .teamContextResolutionFailed:
            return "Unable to resolve team context"
        case .routineResolutionFailed:
            return "Unable to resolve routine for the team"
        case .sessionContextResolutionFailed:
            return "Unable to resolve session context"
        }
    }
}

class PracticeSessionViewModel: BaseViewModel {

    @Published var sessionDate = Date()
    @Published var focus = ""
    @Published var notes = ""
    @Published var showingAddSession = false
    @Published var viewState = ViewState()

    private let coreDataService: BaseCoreDataService

    init(coreDataService: BaseCoreDataService) {
        self.coreDataService = coreDataService
    }

    /// Get all available categories
    /// - Returns: Array of category objects, empty array if service fails
    func getAllCategories() -> [SkillCategory] {
        SkillCategoryService.shared.getAllCategories()
    }

    func resetForm() {
        sessionDate = Date()
        focus = ""
        notes = ""
        showingAddSession = false
    }
}
