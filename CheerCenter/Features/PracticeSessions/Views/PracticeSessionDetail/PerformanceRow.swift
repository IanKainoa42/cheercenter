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
                                .padding(6)
                                .background(Color.secondary.opacity(0.1))
                                .clipShape(Circle())
                        }
                        .accessibilityLabel("Reset deduction")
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
                        .accessibilityLabel("Add 0.15 deduction")

                        Button("0.25") {
                            applyDeduction(0.25)
                        }
                        .accessibilityLabel("Add 0.25 deduction")

                        Text("Athlete Falls")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }

                    // Building Deductions
                    Group {
                        Button("0.25") {
                            applyDeduction(0.25)
                        }
                        .accessibilityLabel("Add 0.25 deduction")

                        Button("0.75") {
                            applyDeduction(0.75)
                        }
                        .accessibilityLabel("Add 0.75 deduction")

                        Button("1.25") {
                            applyDeduction(1.25)
                        }
                        .accessibilityLabel("Add 1.25 deduction")
                    }
                    Text("Building")
                        .font(.caption2)
                        .foregroundColor(.secondary)

                    // Rule Violations
                    Group {
                        Button("0.05") {
                            applyDeduction(0.05)
                        }
                        .accessibilityLabel("Add 0.05 deduction")

                        Button("5.0") {
                            applyDeduction(5.0)
                        }
                        .accessibilityLabel("Add 5.0 deduction")

                        Text("Rule Violations")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }

                    // Special Status
                    Group {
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
