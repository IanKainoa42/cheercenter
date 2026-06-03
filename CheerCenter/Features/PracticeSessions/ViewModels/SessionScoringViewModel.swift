//
//  SessionScoringViewModel.swift
//  CheerCenter
//
//  Created by Ian Richardson on 1/9/26.
//

import CheerRulesKit
import CoreData
import Foundation
import SwiftUI

/// Helper struct for holding transient execution score state
struct ExecutionScoreState {
    var stuntBasesDeduction: Double = 0.0
    var stuntTopDeduction: Double = 0.0
    var stuntTransitionsDeduction: Double = 0.0
    var stuntSyncDeduction: Double = 0.0

    var pyramidBasesDeduction: Double = 0.0
    var pyramidTopDeduction: Double = 0.0
    var pyramidTransitionsDeduction: Double = 0.0
    var pyramidSyncDeduction: Double = 0.0

    var tossTopDeduction: Double = 0.0
    var tossBasesDeduction: Double = 0.0
    var tossHeightDeduction: Double = 0.0

    var jumpLegsDeduction: Double = 0.0
    var jumpArmsDeduction: Double = 0.0
    var jumpSyncDeduction: Double = 0.0

    var standingTumbleApproachDeduction: Double = 0.0
    var standingTumbleBodyDeduction: Double = 0.0
    var standingTumbleLandingsDeduction: Double = 0.0
    var standingTumbleSyncDeduction: Double = 0.0

    var runningTumbleApproachDeduction: Double = 0.0
    var runningTumbleBodyDeduction: Double = 0.0
    var runningTumbleLandingsDeduction: Double = 0.0
    var runningTumbleSyncDeduction: Double = 0.0
}

extension ExecutionScoreState {
    /// True when at least one execution deduction has been entered. Used to decide
    /// whether to persist an `ExecutionScoreSheet` — an all-zero sheet would render
    /// as a misleading "perfect execution" score for sessions that were never scored.
    var hasAnyDeduction: Bool {
        let total =
            stuntBasesDeduction + stuntTopDeduction + stuntTransitionsDeduction + stuntSyncDeduction
            + pyramidBasesDeduction + pyramidTopDeduction + pyramidTransitionsDeduction
            + pyramidSyncDeduction
            + tossTopDeduction + tossBasesDeduction + tossHeightDeduction
            + jumpLegsDeduction + jumpArmsDeduction + jumpSyncDeduction
            + standingTumbleApproachDeduction + standingTumbleBodyDeduction
            + standingTumbleLandingsDeduction + standingTumbleSyncDeduction
            + runningTumbleApproachDeduction + runningTumbleBodyDeduction
            + runningTumbleLandingsDeduction + runningTumbleSyncDeduction
        return total > 0
    }

    /// Copies the entered deductions onto a Core Data `ExecutionScoreSheet`.
    func apply(to sheet: ExecutionScoreSheet) {
        sheet.stuntBasesDeduction = stuntBasesDeduction
        sheet.stuntTopDeduction = stuntTopDeduction
        sheet.stuntTransitionsDeduction = stuntTransitionsDeduction
        sheet.stuntSyncDeduction = stuntSyncDeduction
        sheet.pyramidBasesDeduction = pyramidBasesDeduction
        sheet.pyramidTopDeduction = pyramidTopDeduction
        sheet.pyramidTransitionsDeduction = pyramidTransitionsDeduction
        sheet.pyramidSyncDeduction = pyramidSyncDeduction
        sheet.tossTopDeduction = tossTopDeduction
        sheet.tossBasesDeduction = tossBasesDeduction
        sheet.tossHeightDeduction = tossHeightDeduction
        sheet.jumpLegsDeduction = jumpLegsDeduction
        sheet.jumpArmsDeduction = jumpArmsDeduction
        sheet.jumpSyncDeduction = jumpSyncDeduction
        sheet.standingTumbleApproachDeduction = standingTumbleApproachDeduction
        sheet.standingTumbleBodyDeduction = standingTumbleBodyDeduction
        sheet.standingTumbleLandingsDeduction = standingTumbleLandingsDeduction
        sheet.standingTumbleSyncDeduction = standingTumbleSyncDeduction
        sheet.runningTumbleApproachDeduction = runningTumbleApproachDeduction
        sheet.runningTumbleBodyDeduction = runningTumbleBodyDeduction
        sheet.runningTumbleLandingsDeduction = runningTumbleLandingsDeduction
        sheet.runningTumbleSyncDeduction = runningTumbleSyncDeduction
    }
}

/// Manages scoring calculations for practice sessions
@MainActor
final class SessionScoringViewModel: ObservableObject {
    // MARK: - Published Properties

    @Published var calculatedScore: Double?
    @Published var scoringGuidance: String?
    @Published var isCalculatingScore = false
    @Published var executionScoreState = ExecutionScoreState()
    @Published var viewState = ViewState()

    // MARK: - Dependencies

    private let context: NSManagedObjectContext

    // MARK: - Initialization

    init(context: NSManagedObjectContext) {
        self.context = context
    }

    // MARK: - Public Methods

    func calculateScore(for team: Team) async {
        await withLoading(
            operation: {
                let scoringService = ScoringService(context: self.context)
                let score = try scoringService.calculateRoutineScore(for: team)
                let guidance = try scoringService.generateScoringGuidance(for: team)

                await MainActor.run {
                    self.calculatedScore = score?.totalScore
                    self.scoringGuidance =
                        guidance.first?.message ?? "No specific guidance available"
                }
            },
            onError: { error in
                self.scoringGuidance = "Error calculating score: \(error.localizedDescription)"
            })
    }

    // MARK: - Private Methods

    private func withLoading<T>(
        operation: @escaping () async throws -> T,
        onSuccess: ((T) -> Void)? = nil,
        onError: ((Error) -> Void)? = nil
    ) async {
        isCalculatingScore = true
        viewState.clearError()

        do {
            let result = try await operation()
            if let onSuccess = onSuccess {
                await MainActor.run {
                    onSuccess(result)
                }
            }
        } catch {
            await MainActor.run {
                viewState.setError(error)
                onError?(error)
            }
        }

        isCalculatingScore = false
    }
}
