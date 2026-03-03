import SwiftUI

struct RoutineSetupGuideView: View {
    @ObservedObject var routine: Routine
    @ObservedObject var scoringEngine: RoutineScoringEngine
    @State private var isExpanded: Bool = true

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            DisclosureGroup(isExpanded: $isExpanded) {
                if let readiness = scoringEngine.scoringReadiness {
                    VStack(spacing: 12) {
                        Divider()
                            .padding(.vertical, 4)

                        // 1. Stunt Quantity
                        Group {
                            ReadinessRow(
                                title: "Stunt Quantity",
                                status: readiness.stuntQuantity,
                                icon: "person.3.fill"
                            )
                            ReadinessRow(
                                title: "Stunt Difficulty (Skills by Most)",
                                status: readiness.stuntDifficultySkillsByMost,
                                icon: "star.fill"
                            )
                            ReadinessRow(
                                title: "Stunt Degree of Difficulty",
                                status: readiness.stuntDegreeOfDifficulty,
                                icon: "chart.bar.fill"
                            )
                            ReadinessRow(
                                title: "Stunt Max Participation",
                                status: readiness.stuntMaxParticipation,
                                icon: "person.3.sequence.fill"
                            )
                        }

                        // 2. Standing Tumbling
                        Group {
                            ReadinessRow(
                                title: "Standing Tumbling (Sync)",
                                status: readiness.standingTumblingMajoritySync,
                                icon: "figure.roll"
                            )
                            ReadinessRow(
                                title: "Standing Tumbling (Most)",
                                status: readiness.standingTumblingMost,
                                icon: "figure.roll"
                            )
                        }

                        // 3. Running Tumbling
                        Group {
                            ReadinessRow(
                                title: "Running Tumbling (Cumulative)",
                                status: readiness.runningTumblingCumulative,
                                icon: "figure.run"
                            )
                            ReadinessRow(
                                title: "Running Tumbling (Sync)",
                                status: readiness.runningTumblingMostSync,
                                icon: "figure.run"
                            )
                        }

                        // 4. Tosses
                        ReadinessRow(
                            title: "Tosses",
                            status: readiness.tossQuantity,
                            icon: "arrow.up.circle"
                        )

                        // 5. Jumps
                        ReadinessRow(
                            title: "Jumps",
                            status: readiness.jumpQuantity,
                            icon: "figure.jump"
                        )

                        // 6. Pyramid
                        Group {
                            ReadinessRow(
                                title: "Pyramid Skills",
                                status: readiness.pyramidSkillsCount,
                                icon: "triangle"
                            )
                            ReadinessRow(
                                title: "Pyramid Structures",
                                status: readiness.pyramidStructuresCount,
                                icon: "triangle"
                            )
                        }
                    }
                    .padding(.top, 4)
                } else {
                    // Loading or empty state
                    HStack {
                        Spacer()
                        ProgressView()
                            .scaleEffect(0.8)
                        Text("Calculating readiness...")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Spacer()
                    }
                    .padding(.vertical, 8)
                }
            } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Routine Setup & Readiness")
                            .font(.headline)
                            .foregroundColor(.primary)

                        if let readiness = scoringEngine.scoringReadiness {
                            ProgressView(value: readiness.overallProgress)
                                .tint(readiness.isFullyReady ? .green : AppConfiguration.Colors.primary)
                                .frame(height: 4)
                        }
                    }

                    Spacer()

                    if let readiness = scoringEngine.scoringReadiness {
                        Text("\(Int(readiness.overallProgress * 100))%")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .foregroundColor(readiness.isFullyReady ? .green : .secondary)
                    }
                }
            }
            .accentColor(.primary)
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: AppConfiguration.UI.mediumCornerRadius)
                .fill(Color.secondary.opacity(0.05))
        )
        .overlay(
            RoundedRectangle(cornerRadius: AppConfiguration.UI.mediumCornerRadius)
                .stroke(Color.secondary.opacity(0.1), lineWidth: 1)
        )
    }
}

private struct ReadinessRow: View {
    let title: String
    let status: QuantityStatus
    let icon: String

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            ZStack {
                Circle()
                    .fill(status.isComplete ? Color.green : Color.secondary.opacity(0.1))
                    .frame(width: 32, height: 32)

                Image(systemName: status.isComplete ? "checkmark" : icon)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(status.isComplete ? .white : .secondary)
            }

            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    Text(title)
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.primary)

                    Spacer()

                    Text("\(status.current)/\(status.required)")
                        .font(.caption2)
                        .fontWeight(.bold)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(
                            status.isComplete ? Color.green.opacity(0.1) : Color.orange.opacity(0.1)
                        )
                        .foregroundColor(status.isComplete ? .green : .orange)
                        .cornerRadius(AppConfiguration.UI.smallCornerRadius)
                }

                HStack {
                    Text(status.label)
                        .font(.caption)
                        .foregroundColor(.secondary)

                    Spacer()

                    if !status.isComplete {
                        ProgressView(value: status.progress)
                            .progressViewStyle(.linear)
                            .frame(width: 60)
                    }
                }
            }
        }
        .opacity(status.isComplete ? 0.6 : 1.0)
    }
}
