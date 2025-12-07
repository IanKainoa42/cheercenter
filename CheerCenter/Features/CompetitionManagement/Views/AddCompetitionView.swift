import SwiftUI

struct AddCompetitionView: View {
    @EnvironmentObject private var viewModel: CompetitionViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                competitionDetailsSection
                scoreSheetSection
                notesSection
            }
            .navigationTitle(
                viewModel.selectedCompetition == nil ? "New Competition" : "Edit Competition"
            )
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        viewModel.resetForm()
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        Task {
                            await viewModel.saveCompetition()
                            dismiss()
                        }
                    }
                    .disabled(!viewModel.isFormValid)
                }
            }
        }
    }

    // MARK: - Competition Details Section

    private var competitionDetailsSection: some View {
        SwiftUI.Section("Competition Details") {
            TextField("Competition Name", text: $viewModel.competitionName)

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
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - Score Sheet Section

    private var scoreSheetSection: some View {
        SwiftUI.Section {
            ForEach(viewModel.scoreSheets.indices, id: \.self) { index in
                ScoreSheetFormRow(
                    scoreSheet: $viewModel.scoreSheets[index],
                    onDelete: {
                        viewModel.removeScoreSheet(at: index)
                    }
                )
            }

            Button {
                viewModel.addScoreSheet()
            } label: {
                Label("Add Score Category", systemImage: "plus.circle")
            }
        } header: {
            Text("Score Sheets")
        } footer: {
            Text("Add scores for each category judged at this competition.")
        }
    }

    // MARK: - Notes Section

    private var notesSection: some View {
        SwiftUI.Section("Notes") {
            TextEditor(text: $viewModel.notes)
                .frame(minHeight: 100)
        }
    }
}

// MARK: - Score Sheet Form Row

struct ScoreSheetFormRow: View {
    @Binding var scoreSheet: ScoreSheetFormData
    let onDelete: () -> Void

    @State private var isExpanded = true

    var body: some View {
        DisclosureGroup(isExpanded: $isExpanded) {
            VStack(spacing: 12) {
                HStack {
                    Text("Raw Score")
                    Spacer()
                    TextField("0.0", value: $scoreSheet.rawScore, format: .number)
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                        .frame(width: 80)
                }

                HStack {
                    Text("Deductions")
                    Spacer()
                    TextField("0.0", value: $scoreSheet.deductions, format: .number)
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                        .frame(width: 80)
                }

                HStack {
                    Text("Max Score")
                    Spacer()
                    TextField("10.0", value: $scoreSheet.maxScore, format: .number)
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                        .frame(width: 80)
                }

                HStack {
                    Text("Final Score")
                        .fontWeight(.semibold)
                    Spacer()
                    Text(String(format: "%.2f", scoreSheet.finalScore))
                        .fontWeight(.bold)
                        .foregroundColor(scoreSheet.finalScore >= 0 ? .primary : .red)
                }

                TextField("Judge Notes (optional)", text: $scoreSheet.judgeNotes, axis: .vertical)
                    .lineLimit(2...4)
            }
            .padding(.vertical, 4)
        } label: {
            HStack {
                Picker("Category", selection: $scoreSheet.category) {
                    ForEach(ScoreCategory.allCases.sorted { $0.displayOrder < $1.displayOrder }) {
                        category in
                        Label(category.rawValue, systemImage: category.icon)
                            .tag(category)
                    }
                }
                .labelsHidden()

                Spacer()

                Button(role: .destructive) {
                    onDelete()
                } label: {
                    Image(systemName: "trash")
                        .foregroundColor(.red)
                }
                .buttonStyle(.plain)
            }
        }
    }
}

// MARK: - Preview

#Preview {
    AddCompetitionView()
        .environmentObject(CompetitionViewModel())
}
