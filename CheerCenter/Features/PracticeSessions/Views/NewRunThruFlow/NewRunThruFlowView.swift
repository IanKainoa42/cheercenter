//
//  NewRunThruFlowView.swift
//  CheerCenter
//
//  Created by Ian Richardson on 2/2/26.
//

import SwiftUI

/// Container view managing the 4-phase run-thru flow navigation
/// Phases: Setup → Live Recording → Detail Entry → Summary
struct NewRunThruFlowView: View {
    @StateObject private var viewModel: NewRunThruViewModel
    @Environment(\.dismiss) private var dismiss

    let team: Team
    let onSessionCreated: ((PracticeSession) -> Void)?

    init(team: Team, onSessionCreated: ((PracticeSession) -> Void)? = nil) {
        self.team = team
        self.onSessionCreated = onSessionCreated
        self._viewModel = StateObject(wrappedValue: NewRunThruViewModel(team: team))
    }

    var body: some View {
        NavigationStack {
            ZStack {
                // Background
                AppConfiguration.Colors.secondaryBackground
                    .ignoresSafeArea()

                // Phase content
                phaseContent
            }
            .animation(.easeInOut(duration: 0.3), value: viewModel.currentPhase)
        }
        .interactiveDismissDisabled(viewModel.currentPhase != .setup)
    }

    @ViewBuilder
    private var phaseContent: some View {
        switch viewModel.currentPhase {
        case .setup:
            RunThruSetupView(viewModel: viewModel)

        case .liveRecording:
            RunThruLiveRecordingView(viewModel: viewModel)

        case .detailEntry:
            RunThruDetailEntryView(viewModel: viewModel)

        case .summary:
            RunThruSummaryView(
                viewModel: viewModel,
                onSaveComplete: { session in
                    onSessionCreated?(session)
                    dismiss()
                },
                onDismiss: {
                    dismiss()
                }
            )
        }
    }
}

// MARK: - Preview

#Preview {
    NewRunThruFlowView(team: Team())
}
