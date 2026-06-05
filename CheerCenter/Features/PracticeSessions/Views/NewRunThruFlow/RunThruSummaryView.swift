//
//  RunThruSummaryView.swift
//  CheerCenter
//
//  Created by Ian Richardson on 2/2/26.
//

import SwiftUI

/// Phase 4: Summary screen showing run-thru results before saving
struct RunThruSummaryView: View {
    @ObservedObject var viewModel: NewRunThruViewModel
    @State private var isSaving: Bool = false
    @State private var saveError: Error?
    @State private var showingErrorAlert: Bool = false
    @State private var showingDiscardAlert: Bool = false

    let onSaveComplete: (PracticeSession) -> Void
    let onDismiss: () -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Main stats card
                mainStatsCard

                // Section breakdown
                sectionBreakdownCard

                // Deductions summary
                deductionsSummaryCard

                // Problems list
                if !viewModel.summaryData.problems.isEmpty {
                    problemsListCard
                }

                // Save button
                saveButton
            }
            .padding()
        }
        .navigationTitle("Summary")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigation) {
                Button(action: {
                    viewModel.goBack()
                }) {
                    HStack(spacing: 4) {
                        Image(systemName: "chevron.left")
                            .accessibilityHidden(true)
                        Text("Details")
                    }
                }
                .accessibilityLabel("Back to Details")
                .disabled(isSaving)
            }
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") {
                    showingDiscardAlert = true
                }
                .disabled(isSaving)
            }
        }
        .alert("Discard Recording?", isPresented: $showingDiscardAlert) {
            Button("Discard", role: .destructive) {
                onDismiss()
            }
            Button("Keep Editing", role: .cancel) {}
        } message: {
            Text("This session will be lost.")
        }
        .alert("Save Failed", isPresented: $showingErrorAlert) {
            Button("OK") {}
        } message: {
            Text(saveError?.localizedDescription ?? "An unknown error occurred.")
        }
    }

    // MARK: - Main Stats Card

    private var mainStatsCard: some View {
        let summary = viewModel.summaryData

        return VStack(spacing: 16) {
            // Hit percentage - large display
            VStack(spacing: 4) {
                Text(String(format: "%.0f%%", summary.hitPercentage))
                    .font(.system(size: 64, weight: .bold, design: .rounded))
                    .foregroundColor(hitPercentageColor(summary.hitPercentage))

                Text("Hit Rate")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Hit Rate: \(String(format: "%.0f%%", summary.hitPercentage))")

            Divider()

            // Hit count display
            HStack(spacing: 32) {
                VStack(spacing: 4) {
                    Text("\(summary.hitCount)")
                        .font(.title)
                        .fontWeight(.bold)
                        .foregroundColor(.green)
                    Text("Hits")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Hits: \(summary.hitCount)")

                VStack(spacing: 4) {
                    Text("\(summary.totalAttempts - summary.hitCount)")
                        .font(.title)
                        .fontWeight(.bold)
                        .foregroundColor(summary.totalAttempts - summary.hitCount > 0 ? .red : .green)
                    Text("Issues")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Issues: \(summary.totalAttempts - summary.hitCount)")

                VStack(spacing: 4) {
                    Text("\(summary.totalAttempts)")
                        .font(.title)
                        .fontWeight(.bold)
                    Text("Total")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Total: \(summary.totalAttempts)")
            }
        }
        .padding(AppConfiguration.UI.largePadding)
        .frame(maxWidth: .infinity)
        .background(AppConfiguration.Colors.cardBackground)
        .cornerRadius(AppConfiguration.UI.largeCornerRadius)
        .shadow(color: AppConfiguration.UI.Shadow.color, radius: AppConfiguration.UI.Shadow.radius)
    }

    // MARK: - Section Breakdown Card

    private var sectionBreakdownCard: some View {
        let summary = viewModel.summaryData

        return VStack(alignment: .leading, spacing: 12) {
            Text("Section Breakdown")
                .font(.headline)

            ForEach(summary.sectionBreakdown, id: \.section) { item in
                HStack {
                    // Section color indicator
                    RoundedRectangle(cornerRadius: AppConfiguration.UI.smallCornerRadius)
                        .fill(sectionColor(for: item.section))
                        .frame(width: 4, height: 24)
                        .accessibilityHidden(true)

                    Text(item.section)
                        .font(.subheadline)

                    Spacer()

                    // Progress bar
                    GeometryReader { geometry in
                        ZStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: AppConfiguration.UI.smallCornerRadius)
                                .fill(AppConfiguration.Colors.tertiaryBackground)
                                .frame(height: 8)

                            let progress = item.attempts > 0 ? Double(item.hits) / Double(item.attempts) : 0
                            RoundedRectangle(cornerRadius: AppConfiguration.UI.smallCornerRadius)
                                .fill(hitPercentageColor(progress * 100))
                                .frame(width: geometry.size.width * progress, height: 8)
                        }
                    }
                    .frame(width: 80, height: 8)
                    .accessibilityHidden(true)

                    Text("\(item.hits)/\(item.attempts)")
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundColor(.secondary)
                        .frame(width: 40, alignment: .trailing)
                }
                .accessibilityElement(children: .combine)
                .accessibilityValue("\(item.hits) out of \(item.attempts)")
            }
        }
        .padding()
        .background(AppConfiguration.Colors.cardBackground)
        .cornerRadius(AppConfiguration.UI.mediumCornerRadius)
    }

    // MARK: - Deductions Summary Card

    private var deductionsSummaryCard: some View {
        let summary = viewModel.summaryData

        return HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Total Deductions")
                    .font(.headline)
                Text("Points lost from execution")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            Text(String(format: "-%.2f", summary.totalDeduction))
                .font(.title)
                .fontWeight(.bold)
                .foregroundColor(summary.totalDeduction > 0 ? .red : .green)
        }
        .padding()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Total Deductions, \(String(format: "%.2f", summary.totalDeduction)) points lost from execution")
        .background(AppConfiguration.Colors.cardBackground)
        .cornerRadius(AppConfiguration.UI.mediumCornerRadius)
    }

    // MARK: - Problems List Card

    private var problemsListCard: some View {
        let summary = viewModel.summaryData

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Issues")
                    .font(.headline)

                Spacer()

                Text("\(summary.problems.count) total")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Issues, \(summary.problems.count) total")

            ForEach(summary.problems) { problem in
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(problem.skillName)
                            .font(.subheadline)
                            .fontWeight(.medium)

                        HStack(spacing: 4) {
                            if let athleteName = problem.athleteName {
                                Text(athleteName)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            } else if let groupName = problem.stuntGroupName {
                                Text(groupName)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            } else {
                                Text("Group")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }

                            Text("•")
                                .foregroundColor(.secondary)
                                .accessibilityHidden(true)

                            Text(problem.mistakeType.rawValue)
                                .font(.caption)
                                .foregroundColor(problem.mistakeType.color)
                        }
                    }

                    Spacer()

                    Text(String(format: "-%.2f", problem.deduction))
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(.red)
                }
                .padding(.vertical, 8)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(problem.skillName), \(problem.athleteName ?? problem.stuntGroupName ?? "Group"), \(problem.mistakeType.rawValue), \(String(format: "-%.2f", problem.deduction)) points")

                if problem.id != summary.problems.last?.id {
                    Divider()
                }
            }
        }
        .padding()
        .background(AppConfiguration.Colors.cardBackground)
        .cornerRadius(AppConfiguration.UI.mediumCornerRadius)
    }

    // MARK: - Save Button

    private var saveButton: some View {
        ActionButtonView(
            title: "Save Session",
            action: saveSession,
            style: .primary,
            isLoading: isSaving,
            isDisabled: isSaving,
            iconName: "checkmark.circle.fill"
        )
    }

    // MARK: - Actions

    private func saveSession() {
        isSaving = true

        Task { @MainActor in
            do {
                let session = try await viewModel.saveSession()
                isSaving = false
                onSaveComplete(session)
            } catch {
                isSaving = false
                saveError = error
                showingErrorAlert = true
            }
        }
    }

    // MARK: - Helpers

    private func hitPercentageColor(_ percentage: Double) -> Color {
        if percentage >= 95 {
            return .green
        } else if percentage >= 85 {
            return .yellow
        } else if percentage >= 75 {
            return .orange
        } else {
            return .red
        }
    }

    private func sectionColor(for section: String) -> Color {

        if section.localizedCaseInsensitiveContains("stunt") || section.localizedCaseInsensitiveContains("pyramid") {
            return AppConfiguration.Colors.primary
        } else if section.localizedCaseInsensitiveContains("tumbling") {
            return .purple
        } else if section.localizedCaseInsensitiveContains("toss") {
            return .orange
        } else if section.localizedCaseInsensitiveContains("jump") {
            return .green
        } else if section.localizedCaseInsensitiveContains("dance") {
            return .pink
        } else {
            return .gray
        }
    }
}
