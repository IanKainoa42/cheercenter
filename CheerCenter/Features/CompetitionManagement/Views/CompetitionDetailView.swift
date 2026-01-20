import SwiftUI

struct CompetitionDetailView: View {
    let competition: Competition
    @EnvironmentObject private var viewModel: CompetitionViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var selectedTab = 0

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Tab selector
                Picker("View", selection: $selectedTab) {
                    Text("Details").tag(0)
                    Text("Analytics").tag(1)
                }
                .pickerStyle(.segmented)
                .padding()

                if selectedTab == 0 {
                    // Traditional detail view
                    List {
                        overviewSection
                        scoresSection
                        deductionsSection
                        notesSection
                    }
                } else {
                    // Analytics dashboard
                    CompetitionAnalyticsView(competition: competition)
                }
            }
            .navigationTitle(competition.name ?? "Competition")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .primaryAction) {
                    Button {
                        dismiss()
                        Task {
                            // Delay the action to avoid UI conflicts during dismissal
                            try? await Task.sleep(nanoseconds: 300_000_000) // 0.3s
                            viewModel.prepareForEdit(competition)
                        }
                    } label: {
                        Label("Edit", systemImage: "pencil")
                    }
                }
            }
        }

    }

    // MARK: - Overview Section

    private var overviewSection: some View {
        SwiftUI.Section("Details") {
            LabeledContent("Event Type") {
                Label(
                    competition.eventTypeEnum.rawValue, systemImage: competition.eventTypeEnum.icon)
            }

            LabeledContent("Date") {
                Text(competition.formattedDate)
            }

            if let location = competition.location, !location.isEmpty {
                LabeledContent("Location") {
                    Text(location)
                }
            }

            if competition.placement > 0 {
                LabeledContent("Placement") {
                    PlacementBadge(placement: competition.placement)
                }
            }

            LabeledContent("Total Score") {
                Text(String(format: "%.2f", competition.totalScore))
                    .fontWeight(.bold)
            }
        }
    }

    // MARK: - Scores Section

    private var scoresSection: some View {
        SwiftUI.Section("Score Breakdown") {
            if competition.scoreSheetsArray.isEmpty {
                Text("No scores recorded")
                    .foregroundColor(.secondary)
                    .italic()
            } else {
                ForEach(competition.scoreSheetsArray) { sheet in
                    ScoreSheetRow(sheet: sheet)
                }
            }
        }
    }

    // MARK: - Deductions Section

    @ViewBuilder
    private var deductionsSection: some View {
        if !competition.deductionsArray.isEmpty {
            SwiftUI.Section("Deductions") {
                ForEach(competition.deductionsArray, id: \.self) { deduction in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(deduction.performanceStatus.rawValue)
                                .font(.subheadline)
                                .fontWeight(.medium)
                            if let skill = deduction.skill {
                                Text(skill.name ?? "Skill")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            } else if let group = deduction.stuntGroup {
                                Text(group.name ?? "Group")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            } else if let athlete = deduction.athlete {
                                Text(athlete.name ?? "Athlete")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                        Spacer()
                        Text(String(format: "-%.2f", deduction.amount))
                            .font(.headline)
                            .foregroundColor(.red)
                    }
                }
            }
        }
    }

    // MARK: - Notes Section

    @ViewBuilder
    private var notesSection: some View {
        if let notes = competition.notes, !notes.isEmpty {
            SwiftUI.Section("Notes") {
                Text(notes)
                    .foregroundColor(.secondary)
            }
        }
    }
}

// MARK: - Score Sheet Row

struct ScoreSheetRow: View {
    let sheet: ScoreSheet

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label(sheet.categoryEnum.rawValue, systemImage: sheet.categoryEnum.icon)
                    .font(.headline)

                Spacer()

                Text(String(format: "%.2f", sheet.finalScore))
                    .font(.title3)
                    .fontWeight(.bold)
            }

            HStack(spacing: 16) {
                VStack(alignment: .leading) {
                    Text("Raw")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text(String(format: "%.2f", sheet.rawScore))
                        .font(.subheadline)
                }

                VStack(alignment: .leading) {
                    Text("Deductions")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text(String(format: "-%.2f", sheet.deductions))
                        .font(.subheadline)
                        .foregroundColor(.red)
                }

                if sheet.maxScore > 0 {
                    VStack(alignment: .leading) {
                        Text("Max")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text(String(format: "%.2f", sheet.maxScore))
                            .font(.subheadline)
                    }

                    Spacer()

                    VStack(alignment: .trailing) {
                        Text("Score %")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text(String(format: "%.0f%%", sheet.scorePercentage))
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .foregroundColor(scoreColor)
                    }
                }
            }

            if let notes = sheet.judgeNotes, !notes.isEmpty {
                Text(notes)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(.top, 4)
            }
        }
        .padding(.vertical, 4)
    }

    private var scoreColor: Color {
        let percentage = sheet.scorePercentage
        switch percentage {
        case 90...100: return .green
        case 75..<90: return .blue
        case 60..<75: return .orange
        default: return .red
        }
    }
}

// MARK: - Preview

#Preview {
    let context = PersistenceController.preview.container.viewContext

    let competition = Competition(context: context)
    competition.id = UUID()
    competition.name = "Spring Championship"
    competition.date = Date()
    competition.location = "Convention Center"
    competition.eventType = EventType.competition.rawValue
    competition.placement = 2

    let sheet1 = ScoreSheet(context: context)
    sheet1.id = UUID()
    sheet1.categoryName = ScoreCategory.stuntDifficulty.rawValue
    sheet1.rawScore = 9.2
    sheet1.deductions = 0.5
    sheet1.finalScore = 8.7
    sheet1.maxScore = 10.0
    sheet1.competition = competition

    let sheet2 = ScoreSheet(context: context)
    sheet2.id = UUID()
    sheet2.categoryName = ScoreCategory.pyramidDifficulty.rawValue
    sheet2.rawScore = 8.8
    sheet2.deductions = 0.3
    sheet2.finalScore = 8.5
    sheet2.maxScore = 10.0
    sheet2.competition = competition

    return CompetitionDetailView(competition: competition)
        .environmentObject(CompetitionViewModel())
}
