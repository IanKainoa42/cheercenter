import CoreData
import SwiftUI

struct PerformanceRow: View {
    @ObservedObject var performance: SkillPerformance
    let saveAction: () -> Void
    let label: String

    @FocusState private var isNotesFocused: Bool

    private var statusBinding: Binding<PerformanceStatus> {
        Binding {
            performance.statusValue
        } set: { newStatus in
            let oldStatus = performance.statusValue
            performance.status = newStatus.rawValue
            if shouldAutofill(oldStatus: oldStatus, newStatus: newStatus) {
                performance.deductionValue = newStatus.recommendedDeduction
            }
            saveAction()
        }
    }

    private var deductionBinding: Binding<Double> {
        Binding {
            performance.deductionValue
        } set: { newValue in
            performance.deductionValue = max(0, newValue)
            // Auto-update status based on deduction value
            updateStatusFromDeduction(newValue)
            saveAction()
        }
    }

    private var notesBinding: Binding<String> {
        Binding {
            performance.notes ?? ""
        } set: { newValue in
            performance.notes =
                newValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : newValue
            saveAction()
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Fixed header with athlete name and deduction display
            HStack {
                Text(label)
                    .font(.subheadline)
                    .fontWeight(.medium)
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text(performance.deductionValue, format: .number.precision(.fractionLength(2)))
                        .font(.title3.weight(.semibold))
                        .foregroundColor(performance.deductionValue > 0 ? .red : .green)
                    Text(performance.deductionValue > 0 ? "Deduction" : "Hit")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }

            // Deduction input and quick buttons in stable layout
            VStack(spacing: 8) {
                // Manual deduction input
                HStack {
                    Text("Deduction")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .frame(width: 60, alignment: .leading)
                    TextField(
                        "0.0", value: deductionBinding,
                        format: .number.precision(.fractionLength(0...2))
                    )
                    .keyboardType(.decimalPad)
                    .textFieldStyle(.roundedBorder)
                    .frame(maxWidth: 80)

                    Spacer()

                    if performance.deductionValue > 0 {
                        Button(action: clearDeduction) {
                            Image(systemName: "arrow.counterclockwise")
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .padding(6)
                                .background(Color.secondary.opacity(0.1))
                                .clipShape(Circle())
                        }
                        .buttonStyle(.plain)
                        .transition(.scale.combined(with: .opacity))
                    }
                }

                // Quick deduction buttons in organized grid
                LazyVGrid(
                    columns: [
                        GridItem(.flexible()),
                        GridItem(.flexible()),
                        GridItem(.flexible()),
                    ], spacing: 6
                ) {
                    // Athlete Falls
                    Group {
                        Button("0.15") {
                            applyDeduction(0.15)
                        }
                        Button("0.25") {
                            applyDeduction(0.25)
                        }
                        Text("Athlete Falls")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }

                    // Building Deductions
                    Group {
                        Button("0.25") {
                            applyDeduction(0.25)
                        }
                        Button("0.75") {
                            applyDeduction(0.75)
                        }
                        Button("1.25") {
                            applyDeduction(1.25)
                        }
                    }

                    // Rule Violations
                    Group {
                        Button("0.05") {
                            applyDeduction(0.05)
                        }
                        Button("5.0") {
                            applyDeduction(5.0)
                        }
                        Text("Rule Violations")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }

                    // Special Status
                    Group {
                        Button("Not Attempted") {
                            performance.status = PerformanceStatus.notAttempted.rawValue
                            performance.deductionValue = 0
                            saveAction()
                        }
                        Spacer()
                        Text("Special")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                }
                .buttonStyle(DeductionButtonStyle())
            }

            // Status picker
            Picker("Status", selection: statusBinding) {
                ForEach(PerformanceStatus.allCases) { status in
                    Text(status.rawValue).tag(status)
                }
            }
            .pickerStyle(.segmented)
            .opacity(0.8)

            // Notes field
            TextField("Notes", text: notesBinding, axis: .vertical)
                .focused($isNotesFocused)
                .lineLimit(1...2)
                .textFieldStyle(.roundedBorder)
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(backgroundColorForPerformance(performance))
        )
    }

    private func applyDeduction(_ deduction: Double) {
        withAnimation(.easeInOut(duration: 0.15)) {
            // Additive logic: Add to existing deduction
            let currentDeduction = performance.deductionValue
            let newDeduction = currentDeduction + deduction
            performance.deductionValue = newDeduction

            updateStatusFromDeduction(newDeduction)
            saveAction()
        }
    }

    private func clearDeduction() {
        withAnimation(.easeInOut(duration: 0.15)) {
            performance.deductionValue = 0
            performance.status = PerformanceStatus.hit.rawValue
            saveAction()
        }
    }

    private func updateStatusFromDeduction(_ deduction: Double) {
        var newStatus: PerformanceStatus

        // Check for exact matches first
        switch deduction {
        case 0:
            newStatus = .hit
        case 0.01:
            newStatus = .imagePolicyUniform
        case 0.05:
            // Ambiguous: could be boundary, time, or general rules. Default to boundary for now or keep existing logic.
            // If current status matches one of the 0.05 ones, keep it?
            // For now, simple mapping:
            newStatus = .boundaryViolation
        case 0.10:
            newStatus = .usasfBuildingOutOfLevel
        case 0.15:
            newStatus = .athleteFall
        case 0.25:
            // Ambiguous: major athlete fall, building bobble, image policy APS.
            // Default to building bobble as it's common? Or major athlete fall?
            // Let's stick to existing logic or default to "Multiple Issues" if it's a sum?
            // Actually, if I click 0.25 button, it sets 0.25.
            // If I click 0.15 + 0.15 = 0.30.
            newStatus = .buildingBobble
        case 0.50:
            newStatus = .usasfAllLevelRules
        case 0.75:
            newStatus = .buildingFall
        case 1.25:
            newStatus = .majorBuildingFall
        case 5.0:
            newStatus = .divisionViolation
        default:
            // For custom deduction values, determine closest status
            if deduction <= 0.005 {
                newStatus = .hit
            } else if deduction <= 0.02 {
                newStatus = .imagePolicyUniform
            } else if deduction <= 0.075 {
                newStatus = .boundaryViolation
            } else if deduction <= 0.125 {
                newStatus = .usasfBuildingOutOfLevel
            } else if deduction <= 0.2 {
                newStatus = .athleteFall
            } else if deduction <= 0.375 {
                // 0.30 falls here.
                // If it's exactly 0.30 (2 falls), we might want "Multiple Issues"
                // But the range logic below overrides exact matches if not careful.
                // Let's use "Multiple Issues" for non-standard values.
                newStatus = .multipleIssues
            } else if deduction <= 0.625 {
                newStatus = .usasfAllLevelRules
            } else if deduction <= 1.0 {
                newStatus = .buildingFall
            } else if deduction <= 3.0 {
                newStatus = .majorBuildingFall
            } else {
                newStatus = .divisionViolation
            }
        }

        // Override for specific sums if needed, e.g. 0.30
        if abs(deduction - 0.30) < 0.001 {
            newStatus = .multipleIssues
        }

        performance.status = newStatus.rawValue
    }

    private func shouldAutofill(oldStatus: PerformanceStatus, newStatus: PerformanceStatus) -> Bool
    {
        let tolerance = 0.05
        return performance.deductionValue <= tolerance
            || abs(performance.deductionValue - oldStatus.recommendedDeduction) <= tolerance
    }

    private func backgroundColorForPerformance(_ performance: SkillPerformance) -> Color {
        let status = performance.statusValue
        switch status {
        case .hit:
            return Color.green.opacity(0.1)
        case .notAttempted:
            return Color.gray.opacity(0.1)
        case .athleteFall, .majorAthleteFall:
            return Color.yellow.opacity(0.1)
        case .buildingBobble:
            return Color.orange.opacity(0.1)
        case .buildingFall, .majorBuildingFall:
            return Color.red.opacity(0.1)
        case .boundaryViolation, .timeLimitViolation:
            return Color.blue.opacity(0.1)
        case .divisionViolation:
            return Color.purple.opacity(0.1)
        case .imagePolicyUniform, .imagePolicyAPS, .usasfGeneralRules, .usasfBuildingOutOfLevel,
            .usasfAllLevelRules:
            return Color(.systemCyan).opacity(0.1)
        case .multipleIssues:
            return Color.orange.opacity(0.1)
        }
    }
}

private struct DeductionButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.caption2)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(Color.blue.opacity(0.1))
                    .overlay(
                        RoundedRectangle(cornerRadius: 6)
                            .stroke(Color.blue.opacity(0.3), lineWidth: 1)
                    )
            )
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}
