import CheerRulesKit
import SwiftUI

struct PerformanceRow: View {
    @ObservedObject var performance: SkillPerformance
    let saveAction: () -> Void
    let label: String

    @FocusState private var isNotesFocused: Bool
    @FocusState private var isDeductionFocused: Bool

    // Local state for debounced text input
    @State private var localDeduction: Double = 0
    @State private var localNotes: String = ""
    @State private var saveTask: Task<Void, Never>?

    // Debounce delay in seconds
    private let debounceDelay: UInt64 = 500_000_000  // 500ms in nanoseconds

    private var statusBinding: Binding<PerformanceStatus> {
        Binding {
            performance.statusValue
        } set: { newStatus in
            let oldStatus = performance.statusValue
            performance.status = newStatus.rawValue
            if shouldAutofill(oldStatus: oldStatus, newStatus: newStatus) {
                performance.deductionValue = newStatus.recommendedDeduction
                localDeduction = newStatus.recommendedDeduction
            }
            saveAction()
        }
    }

    private var deductionBinding: Binding<Double> {
        Binding {
            localDeduction
        } set: { newValue in
            localDeduction = max(0, newValue)
            // Update Core Data immediately (for display) but debounce save
            performance.deductionValue = localDeduction
            updateStatusFromDeduction(localDeduction)
            debouncedSave()
        }
    }

    private var notesBinding: Binding<String> {
        Binding {
            localNotes
        } set: { newValue in
            localNotes = newValue
            // Update Core Data immediately but debounce save
            performance.notes =
                newValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : newValue
            debouncedSave()
        }
    }

    private func debouncedSave() {
        // Cancel any pending save
        saveTask?.cancel()
        // Schedule new save after delay
        saveTask = Task {
            try? await Task.sleep(nanoseconds: debounceDelay)
            if !Task.isCancelled {
                await MainActor.run {
                    saveAction()
                }
            }
        }
    }

    private func saveImmediately() {
        saveTask?.cancel()
        saveAction()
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
                        format: .number.precision(.fractionLength(2))
                    )
                    .accessibilityLabel("Manual Deduction Amount")
                    .focused($isDeductionFocused)
                    .keyboardType(.decimalPad)
                    .textFieldStyle(.roundedBorder)
                    .frame(maxWidth: 80)

                    Spacer()

                    if performance.deductionValue > 0 {
                        Button(action: clearDeduction) {
                            Image(systemName: "arrow.counterclockwise")
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .padding(AppConfiguration.UI.smallPadding)
                                .background(Color.secondary.opacity(0.1))
                                .clipShape(Circle())
                                .frame(minWidth: 44, minHeight: 44)
                                .contentShape(Rectangle())
                        }
                        .accessibilityLabel("Reset deduction")
                        .buttonStyle(.plain)
                        .transition(.scale.combined(with: .opacity))
                    }
                }

                // Quick deduction buttons in organized rows
                VStack(alignment: .leading, spacing: 12) {
                    deductionRow(label: "Athlete Falls") {
                        numericDeductionButton(0.15)
                        numericDeductionButton(0.25)
                    }

                    deductionRow(label: "Building Deductions") {
                        numericDeductionButton(0.25)
                        numericDeductionButton(0.75)
                        numericDeductionButton(1.25)
                    }

                    deductionRow(label: "Rule Violations") {
                        numericDeductionButton(0.05)
                        numericDeductionButton(5.0)
                    }

                    deductionRow(label: "Special Status") {
                        Button("Not Attempted") {
                            performance.status = PerformanceStatus.notAttempted.rawValue
                            performance.deductionValue = 0
                            localDeduction = 0
                            saveImmediately()
                        }
                        Button("Missed Skill") {
                            performance.status = PerformanceStatus.missedSkill.rawValue
                            performance.deductionValue = 0
                            localDeduction = 0
                            saveImmediately()
                        }
                    }
                }
                .buttonStyle(DeductionButtonStyle())
            }

            // Status selector
            PerformanceStatusSelector(
                selection: Binding(
                    get: { statusBinding.wrappedValue },
                    set: { if let val = $0 { statusBinding.wrappedValue = val } }
                ),
                availableTypes: PerformanceStatus.allCases,
                style: .capsule,
                layout: .horizontal,
                showPoints: false
            )

            // Notes field
            TextField("Notes", text: notesBinding, axis: .vertical)
                .focused($isNotesFocused)
                .lineLimit(1...2)
                .textFieldStyle(.roundedBorder)
        }
        .padding(AppConfiguration.UI.mediumPadding)
        .background(
            RoundedRectangle(cornerRadius: AppConfiguration.UI.mediumCornerRadius, style: .continuous)
                .fill(backgroundColorForPerformance(performance))
        )
        .onAppear {
            // Initialize local state from Core Data
            localDeduction = performance.deductionValue
            localNotes = performance.notes ?? ""
        }
        .onChange(of: isDeductionFocused) { _, focused in
            // Save immediately when focus is lost
            if !focused {
                saveImmediately()
            }
        }
        .onChange(of: isNotesFocused) { _, focused in
            // Save immediately when focus is lost
            if !focused {
                saveImmediately()
            }
        }
    }

    private func deductionRow<Content: View>(label: String, @ViewBuilder content: () -> Content)
        -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.caption2)
                .foregroundColor(.secondary)
            HStack(spacing: 8) {
                content()
            }
        }
    }

    private func numericDeductionButton(_ value: Double) -> some View {
        Button("\(value, format: .number)") {
            applyDeduction(value)
        }
        .accessibilityLabel("Add \(value) deduction")
    }

    private func applyDeduction(_ deduction: Double) {
        withAnimation(.easeInOut(duration: 0.15)) {
            // Additive logic: Add to existing deduction
            let newDeduction = localDeduction + deduction
            localDeduction = newDeduction
            performance.deductionValue = newDeduction

            updateStatusFromDeduction(newDeduction)
            saveImmediately()
        }
    }

    private func clearDeduction() {
        withAnimation(.easeInOut(duration: 0.15)) {
            localDeduction = 0
            performance.deductionValue = 0
            performance.status = PerformanceStatus.hit.rawValue
            saveImmediately()
        }
    }

    private func updateStatusFromDeduction(_ deduction: Double) {
        let skillType = performance.skill.map { SkillType.type(for: $0) }
        let newStatus = PerformanceStatus.status(forDeduction: deduction, skillType: skillType)
        performance.status = newStatus.rawValue
    }

    private func shouldAutofill(oldStatus: PerformanceStatus, newStatus: PerformanceStatus) -> Bool {
        let tolerance = 0.05
        return performance.deductionValue <= tolerance
            || abs(performance.deductionValue - oldStatus.recommendedDeduction) <= tolerance
    }

    private func backgroundColorForPerformance(_ performance: SkillPerformance) -> Color {
        let status = performance.statusValue
        switch status {
        case .hit:
            return Color.green.opacity(0.1)
        case .missedSkill, .notAttempted:
            return Color.gray.opacity(0.1)
        case .athleteFall, .majorAthleteFall:
            return Color.yellow.opacity(0.1)
        case .buildingBobble:
            return Color.orange.opacity(0.1)
        case .buildingFall, .majorBuildingFall:
            return Color.red.opacity(0.1)
        case .boundaryViolation, .timeLimitViolation:
            return AppConfiguration.Colors.info.opacity(0.1)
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
                RoundedRectangle(cornerRadius: AppConfiguration.UI.smallCornerRadius)
                    .fill(AppConfiguration.Colors.info.opacity(0.1))
                    .overlay(
                        RoundedRectangle(cornerRadius: AppConfiguration.UI.smallCornerRadius)
                            .stroke(AppConfiguration.Colors.info.opacity(0.3), lineWidth: 1)
                    )
            )
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}
