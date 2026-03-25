import Foundation
import SwiftUI

struct AddCompetitionView: View {
    @EnvironmentObject private var viewModel: CompetitionViewModel
    @Environment(\.dismiss) private var dismiss

    // Note: 'dismiss' environment value is not strictly needed here as we rely on viewModel state
    // to control presentation, but keeping it clean.

    var body: some View {
        ModalFormContainer(
            title: viewModel.selectedCompetition == nil ? "New Competition" : "Edit Competition",
            primaryButtonTitle: viewModel.selectedCompetition == nil ? "Create Competition" : "Update Competition",
            primaryButtonDisabled: !viewModel.isFormValid,
            leadingAction: {
                viewModel.resetForm()
                dismiss()
            },
            errorMessage: viewModel.viewState.error?.localizedDescription,
            isProcessing: viewModel.viewState.isLoading,
            primaryAction: {
                Task {
                    await viewModel.saveCompetition()
                    dismiss()
                }
            }
        ) {
            competitionDetailsSection
            scoreSheetSection
            deductionSection
            notesSection
        }
    }

    // MARK: - Competition Details Section

    private var competitionDetailsSection: some View {
        SwiftUI.Section("Competition Details") {
            TextField("Competition Name", text: $viewModel.competitionName)
                .submitLabel(.done)

            DatePicker("Date", selection: $viewModel.competitionDate, displayedComponents: .date)

            TextField("Location (optional)", text: $viewModel.competitionLocation)

            Picker("Event Type", selection: $viewModel.eventType) {
                ForEach(EventType.allCases) { type in
                    Label(type.rawValue, systemImage: type.icon)
                        .tag(type)
                }
            }

            HStack {
                Text("Placement")
                Spacer()
                TextField("", value: $viewModel.placement, format: .number)
                    .keyboardType(.numberPad)
                    .multilineTextAlignment(.trailing)
                    .frame(width: 60)
                if viewModel.placement != nil {
                    Button {
                        viewModel.placement = nil
                    } label: {
                        Image(systemName: "multiply.circle.fill")
                            .foregroundColor(.secondary)
                    }
                    .buttonStyle(.borderless)
                    .accessibilityLabel("Clear placement")
                }
            }
        }
    }

    // MARK: - Score Sheet Section

    private var scoreSheetSection: some View {
        SwiftUI.Section {
            ForEach(viewModel.scoreSheets.indices, id: \.self) { index in
                ScoreSheetFormRow(
                    scoreSheet: $viewModel.scoreSheets[index]
                )
            }
        } header: {
            Text("Score Sheets")
        } footer: {
            Text("Enter scores for each category.")
        }
    }

    // MARK: - Deductions Section

    private var deductionSection: some View {
        SwiftUI.Section {
            ForEach($viewModel.deductions) { $deduction in
                CompetitionDeductionForm(
                    deduction: $deduction,
                    availableAthletes: viewModel.availableAthletes,
                    availableStuntGroups: viewModel.availableStuntGroups,
                    availableSkills: viewModel.availableSkills
                ) {
                    if let index = viewModel.deductions.firstIndex(where: { $0.id == deduction.id }) {
                        viewModel.removeDeduction(at: index)
                    }
                }
            }

            Button {
                viewModel.addDeduction()
            } label: {
                Label("Add Deduction", systemImage: "plus.circle.fill")
            }
        } header: {
            Text("Global Deductions")
        } footer: {
            Text(
                "Add deductions that apply to the entire routine. Use 'Add Details' to assign to specific athletes or groups."
            )
        }
    }

    private var notesSection: some View {
        SwiftUI.Section("Notes") {
            TextField("General Notes", text: $viewModel.notes, axis: .vertical)
                .lineLimit(3...6)
        }
    }
}
// Removed DeductionRow as it is replaced by CompetitionDeductionForm

// MARK: - Score Sheet Form Row

struct ScoreSheetFormRow: View {
    @Binding var scoreSheet: CompetitionViewModel.ScoreSheetFormData
    @State private var isExpanded = true

    var body: some View {
        DisclosureGroup(isExpanded: $isExpanded) {
            VStack(spacing: 20) {
                // Raw Score
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Raw Score")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        Spacer()
                        Text("\(scoreSheet.rawScore, specifier: "%.1f")")
                            .font(.title3)
                            .fontWeight(.bold)
                            .monospacedDigit()
                    }

                    SteppedScoreInput(
                        value: $scoreSheet.rawScore,
                        range: 0...scoreSheet.maxScore,
                        step: 0.1,
                        showSlider: true,
                        showTextField: false,
                        color: AppConfiguration.Colors.primary,
                        label: "\(scoreSheet.category.rawValue) Score"
                    )
                }

                TextField("Judge Notes (optional)", text: $scoreSheet.judgeNotes, axis: .vertical)
                    .lineLimit(2...4)
                    .textFieldStyle(.roundedBorder)
            }
            .padding(.vertical, 8)
        } label: {
            HStack {
                Label(scoreSheet.category.rawValue, systemImage: scoreSheet.category.icon)
                    .font(.headline)
                    .fontWeight(.medium)

                Spacer()

                if !isExpanded {
                    HStack(spacing: 4) {
                        Text(String(format: "%.1f", scoreSheet.rawScore))
                            .fontWeight(.bold)
                            .foregroundColor(.primary)
                        Text("/ \(scoreSheet.maxScore, specifier: "%.1f")")
                            .foregroundColor(.secondary)
                            .font(.caption)
                    }
                }
            }
        }
    }
}


// MARK: - Preview

#Preview {
    AddCompetitionView()
        .environmentObject(CompetitionViewModel())
}
