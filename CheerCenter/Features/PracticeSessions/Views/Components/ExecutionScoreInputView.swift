import SwiftUI

struct ExecutionScoreInputView: View {
    @Binding var scoreState: ExecutionScoreState

    var body: some View {
        SwiftUI.Form {
            SwiftUI.Section("Stunt Execution") {
                ScoreInputRow(label: "Bases/Spotters", value: $scoreState.stuntBasesDeduction)
                ScoreInputRow(label: "Top Person", value: $scoreState.stuntTopDeduction)
                ScoreInputRow(
                    label: "Transitions/Dismounts", value: $scoreState.stuntTransitionsDeduction)
                ScoreInputRow(label: "Synchronization", value: $scoreState.stuntSyncDeduction)
            }

            SwiftUI.Section("Pyramid Execution") {
                ScoreInputRow(label: "Bases/Spotters", value: $scoreState.pyramidBasesDeduction)
                ScoreInputRow(label: "Top Person", value: $scoreState.pyramidTopDeduction)
                ScoreInputRow(
                    label: "Transitions/Dismounts", value: $scoreState.pyramidTransitionsDeduction)
                ScoreInputRow(label: "Synchronization", value: $scoreState.pyramidSyncDeduction)
            }

            SwiftUI.Section("Toss Execution") {
                ScoreInputRow(label: "Top Person", value: $scoreState.tossTopDeduction)
                ScoreInputRow(label: "Bases/Spotters", value: $scoreState.tossBasesDeduction)
                ScoreInputRow(label: "Height", value: $scoreState.tossHeightDeduction)
            }

            SwiftUI.Section("Jump Execution") {
                ScoreInputRow(label: "Leg Placement", value: $scoreState.jumpLegsDeduction)
                ScoreInputRow(label: "Arm Placement", value: $scoreState.jumpArmsDeduction)
                ScoreInputRow(label: "Synchronization", value: $scoreState.jumpSyncDeduction)
            }

            SwiftUI.Section("Standing Tumbling Execution") {
                ScoreInputRow(label: "Approach", value: $scoreState.standingTumbleApproachDeduction)
                ScoreInputRow(label: "Body Control", value: $scoreState.standingTumbleBodyDeduction)
                ScoreInputRow(label: "Landings", value: $scoreState.standingTumbleLandingsDeduction)
                ScoreInputRow(
                    label: "Synchronization", value: $scoreState.standingTumbleSyncDeduction)
            }

            SwiftUI.Section("Running Tumbling Execution") {
                ScoreInputRow(label: "Approach", value: $scoreState.runningTumbleApproachDeduction)
                ScoreInputRow(label: "Body Control", value: $scoreState.runningTumbleBodyDeduction)
                ScoreInputRow(label: "Landings", value: $scoreState.runningTumbleLandingsDeduction)
                ScoreInputRow(
                    label: "Synchronization", value: $scoreState.runningTumbleSyncDeduction)
            }
        }
        .navigationTitle("Execution Score")
    }
}

struct ScoreInputRow: View {
    let label: String
    @Binding var value: Double

    var body: some View {
        HStack {
            Text(label)
            Spacer()
            SteppedScoreInput(
                value: $value,
                range: 0...10,
                step: 0.1,
                showSlider: false,
                showTextField: true,
                color: .red,
                label: label
            )
        }
    }
}
