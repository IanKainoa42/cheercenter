import CoreData
import SwiftUI

/// Enhanced athlete row view with comprehensive analytics integration
struct AthleteAnalyticsRowView: View {
    let athlete: Athlete
    @ObservedObject var athleteViewModel: AthleteViewModel
    @ObservedObject var rowViewModel: AthleteAnalyticsRowViewModel
    @State private var isExpanded = false
    @State private var showingFullAnalytics = false

    // Added for compatibility with TeamAthletesTab
    var isMultiSelectMode: Bool = false
    var isSelected: Bool = false
    var onToggleSelection: (() -> Void)?
    var onEdit: ((Athlete) -> Void)?

    init(
        athlete: Athlete, athleteViewModel: AthleteViewModel,
        rowViewModel: AthleteAnalyticsRowViewModel,
        isMultiSelectMode: Bool = false,
        isSelected: Bool = false,
        onToggleSelection: (() -> Void)? = nil,
        onEdit: ((Athlete) -> Void)? = nil
    ) {
        self.athlete = athlete
        self.athleteViewModel = athleteViewModel
        self.rowViewModel = rowViewModel
        self.isMultiSelectMode = isMultiSelectMode
        self.isSelected = isSelected
        self.onToggleSelection = onToggleSelection
        self.onEdit = onEdit
    }

    private var athleteName: String {
        AthleteNameFormatter.shortName(for: athlete)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Main athlete info row with analytics preview
            mainAthleteRow

            // Expanded analytics details
            if isExpanded {
                expandedAnalyticsView
            }
        }
        .contentShape(Rectangle())
        .background(
            RoundedRectangle(cornerRadius: AppConfiguration.UI.cardCornerRadius)
                .fill(
                    isSelected && isMultiSelectMode
                        ? AppConfiguration.Colors.primary.opacity(0.1) : .clear
                )
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: AppConfiguration.UI.cardCornerRadius))
                .shadow(color: .black.opacity(0.05), radius: 2, x: 0, y: 1)
        )
        .onTapGesture {
            if isMultiSelectMode {
                onToggleSelection?()
            } else {
                withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                    isExpanded.toggle()
                }
            }
        }
        .contextMenu {
            Button(action: {
                if let onEdit { onEdit(athlete) }
            }) {
                Label("Edit Athlete", systemImage: "pencil")
            }

            Button(action: {
                showingFullAnalytics = true
            }) {
                Label("View Analytics", systemImage: "chart.bar")
            }
        }
        .onAppear {
            rowViewModel.loadAnalytics()
        }
        .onDisappear {
            rowViewModel.cancelLoading()
        }
        .sheet(isPresented: $showingFullAnalytics) {
            NavigationStack {
                AthleteAnalyticsView(
                    athlete: athlete,
                    context: athlete.managedObjectContext
                        ?? PersistenceController.shared.container.viewContext
                )
            }
            .environment(
                \.managedObjectContext,
                athlete.managedObjectContext ?? PersistenceController.shared.container.viewContext)
        }
    }

    // MARK: - Main Row

    private var mainAthleteRow: some View {
        HStack(spacing: 12) {
            // Selection indicator
            if isMultiSelectMode {
                Button(action: {
                    onToggleSelection?()
                }) {
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .font(.title3)
                        .foregroundColor(isSelected ? .blue : .gray)
                }
                .buttonStyle(.plain)
            }

            // Athlete avatar with performance indicator
            ZStack {
                Circle()
                    .fill(performanceGradient)
                    .frame(width: 50, height: 50)

                Text(String(athleteName.prefix(1).uppercased()))
                    .font(.title3.weight(.bold))
                    .foregroundColor(.white)
            }

            // Athlete info and quick stats
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(athleteName)
                        .font(.headline)
                        .foregroundColor(.primary)

                    Spacer()

                    // Performance grade badge
                    Text(performanceGrade)
                        .font(.caption.weight(.bold))
                        .padding(.horizontal, AppConfiguration.UI.smallPadding)
                        .padding(.vertical, 3)
                        .background(gradeColor)
                        .foregroundColor(.white)
                        .clipShape(Capsule())
                }

                // Role and quick metrics
                HStack(spacing: 16) {
                    Label(rowViewModel.primaryRole, systemImage: roleIcon(rowViewModel.primaryRole))
                        .font(.caption)
                        .foregroundColor(.blue)

                    if rowViewModel.quickStats.totalAttempts > 0 {
                        Label(rowViewModel.quickStats.hitRatePercentage, systemImage: "target")
                            .font(.caption)
                            .foregroundColor(hitRateColor(rowViewModel.quickStats.hitRate))
                    }

                    if rowViewModel.workloadIntensity > 0 {
                        Label(
                            "Load: \(Int(rowViewModel.workloadIntensity * 100))%",
                            systemImage: "gauge"
                        )
                        .font(.caption)
                        .foregroundColor(workloadColor(rowViewModel.workloadIntensity))
                    }

                    Spacer()
                }

                // Quick performance indicators
                if rowViewModel.quickStats.totalAttempts > 0 {
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Form")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                            Text(rowViewModel.quickStats.recentForm)
                                .font(.caption.weight(.medium))
                                .foregroundColor(formColor(rowViewModel.quickStats.recentForm))
                        }

                        VStack(alignment: .leading, spacing: 2) {
                            Text("Attempts")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                            Text("\(rowViewModel.quickStats.totalAttempts)")
                                .font(.caption.weight(.medium))
                                .foregroundColor(.primary)
                        }

                        VStack(alignment: .leading, spacing: 2) {
                            Text("Avg Deduction")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                            Text(rowViewModel.quickStats.formattedDeduction)
                                .font(.caption.weight(.medium))
                                .foregroundColor(
                                    deductionColor(rowViewModel.quickStats.averageDeduction))
                        }

                        Spacer()
                    }
                }
            }

            // Expand indicator and analytics button
            VStack(spacing: 8) {
                Button(action: {
                    showingFullAnalytics = true
                }) {
                    Image(systemName: "chart.bar.xaxis")
                        .font(.title3)
                        .foregroundColor(.blue)
                }

                Button(action: {
                    showingAddSkill = true
                }) {
                    Image(systemName: "plus.circle.fill")
                        .font(.title3)
                        .foregroundColor(.blue)
                }

                Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.horizontal, AppConfiguration.UI.mediumPadding)
        .padding(.vertical, AppConfiguration.UI.mediumPadding)
        .padding(.horizontal, AppConfiguration.UI.mediumPadding)
        .padding(.vertical, AppConfiguration.UI.mediumPadding)
        .sheet(isPresented: $showingAddSkill) {
            AthleteSkillSelectionView(athlete: athlete)
        }
    }

    @State private var showingAddSkill = false

    // MARK: - Expanded Analytics View

    private var expandedAnalyticsView: some View {
        VStack(alignment: .leading, spacing: AppConfiguration.UI.mediumPadding) {
            Divider()
                .padding(.horizontal, AppConfiguration.UI.mediumPadding)

            // Performance highlights
            VStack(alignment: .leading, spacing: 12) {
                Text("Performance Highlights")
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(.primary)
                    .padding(.horizontal, AppConfiguration.UI.mediumPadding)

                if !rowViewModel.topSkills.isEmpty {
                    VStack(alignment: .leading, spacing: AppConfiguration.UI.smallPadding) {
                        Text("Top Performing Skills")
                            .font(.caption.weight(.medium))
                            .foregroundColor(.green)
                            .padding(.horizontal, AppConfiguration.UI.mediumPadding)

                        ForEach(rowViewModel.topSkills) { skill in
                            skillPerformanceRow(skill, color: .green)
                        }
                    }
                }

                if !rowViewModel.improvementSkills.isEmpty {
                    VStack(alignment: .leading, spacing: AppConfiguration.UI.smallPadding) {
                        Text("Needs Improvement")
                            .font(.caption.weight(.medium))
                            .foregroundColor(.orange)
                            .padding(.horizontal, AppConfiguration.UI.mediumPadding)

                        ForEach(rowViewModel.improvementSkills) { skill in
                            skillPerformanceRow(skill, color: .orange)
                        }
                    }
                }
            }

            // Workload breakdown
            if rowViewModel.skillStats.hasSkills {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Skill Assignments")
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(.primary)
                        .padding(.horizontal, AppConfiguration.UI.mediumPadding)

                    LazyVGrid(
                        columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: AppConfiguration.UI.smallPadding
                    ) {
                        workloadCard("Stunts", stuntCount, .purple)
                        workloadCard("Tumbling", tumblingCount, .orange)
                        workloadCard("Jumps", jumpCount, .cyan)
                    }
                    .padding(.horizontal, AppConfiguration.UI.mediumPadding)
                }
            }

            // Traditional skill details for backward compatibility
            if rowViewModel.skillStats.hasSkills {
                VStack(alignment: .leading, spacing: AppConfiguration.UI.smallPadding) {
                    Text("Detailed Skills")
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(.primary)
                        .padding(.horizontal, AppConfiguration.UI.mediumPadding)

                    ForEach(groupedSkills, id: \.sectionName) { section in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(section.sectionName)
                                .font(.caption.weight(.semibold))
                                .foregroundColor(AppConfiguration.Colors.primary)
                                .padding(.horizontal, AppConfiguration.UI.smallPadding)
                                .padding(.vertical, 2)
                                .background(AppConfiguration.Colors.primary.opacity(0.1))
                                .cornerRadius(4)
                                .padding(.horizontal, AppConfiguration.UI.mediumPadding)

                            ForEach(section.skills) { skill in
                                HStack {
                                    Text(skill.skillName)
                                        .font(.caption)
                                        .foregroundColor(.primary)

                                    Spacer()

                                    HStack(spacing: 4) {
                                        Text(skill.difficulty)
                                            .font(.caption2)
                                            .padding(.horizontal, 4)
                                            .padding(.vertical, 2)
                                            .background(
                                                DifficultyColorHelper.color(for: skill.difficulty)
                                            )
                                            .foregroundColor(.white)
                                            .cornerRadius(3)

                                        if skill.isSequence {
                                            Image(systemName: "arrow.triangle.2.circlepath")
                                                .font(.caption2)
                                                .foregroundColor(.orange)
                                        }
                                    }
                                }
                                .padding(.horizontal, 28)
                            }
                        }
                    }
                }
            }
        }
        .padding(.bottom, AppConfiguration.UI.mediumPadding)
    }

    // MARK: - Helper Views

    private func skillPerformanceRow(_ skill: TopSkillPerformance, color: Color) -> some View {
        HStack {
            Circle()
                .fill(color)
                .frame(width: 6, height: 6)

            Text(skill.skillName)
                .font(.caption)
                .foregroundColor(.primary)

            Spacer()

            Text(skill.hitRatePercentage)
                .font(.caption.weight(.medium))
                .foregroundColor(color)

            Text("(\(skill.hits)/\(skill.attempts))")
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .padding(.horizontal, AppConfiguration.UI.mediumPadding)
    }

    private func workloadCard(_ title: String, _ count: Int, _ color: Color) -> some View {
        VStack(spacing: 4) {
            Text("\(count)")
                .font(.title3.weight(.bold))
                .foregroundColor(color)

            Text(title)
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, AppConfiguration.UI.smallPadding)
        .background(
            RoundedRectangle(cornerRadius: AppConfiguration.UI.smallCornerRadius)
                .fill(color.opacity(0.1))
        )
    }

    // MARK: - Computed Properties and Helpers

    private var performanceGradient: LinearGradient {
        let colors: [Color]
        switch rowViewModel.quickStats.recentForm {
        case "Excellent": colors = [.green, .blue]
        case "Good": colors = [.blue, .cyan]
        case "Average": colors = [.orange, .yellow]
        case "Declining": colors = [.orange, .red]
        default: colors = [.red, .purple]
        }
        return LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    private var performanceGrade: String {
        let hitRate = rowViewModel.quickStats.hitRate
        switch hitRate {
        case 0.95...: return "A+"
        case 0.9..<0.95: return "A"
        case 0.85..<0.9: return "A-"
        case 0.8..<0.85: return "B+"
        case 0.75..<0.8: return "B"
        case 0.7..<0.75: return "B-"
        case 0.6..<0.7: return "C"
        case 0.5..<0.6: return "D"
        default: return "F"
        }
    }

    private var gradeColor: Color {
        switch performanceGrade.prefix(1) {
        case "A": return .green
        case "B": return .blue
        case "C": return .orange
        case "D": return .red
        default: return .purple
        }
    }

    private var athleteSkillCount: Int {
        rowViewModel.skillStats.totalSkills
    }

    private var stuntCount: Int {
        rowViewModel.skillAssignments.filter {
            OfficialSkillsData.shared.isStuntSkillName($0.skillName)
        }.count
    }

    private var tumblingCount: Int {
        rowViewModel.skillAssignments.filter {
            OfficialSkillsData.shared.isTumblingSkillName($0.skillName)
        }.count
    }

    private var jumpCount: Int {
        rowViewModel.skillAssignments.filter {
            OfficialSkillsData.shared.isJumpSkillName($0.skillName)
        }
        .count
    }

    private func roleIcon(_ role: String) -> String {
        switch role {
        case "Stunt Specialist": return "person.2.fill"
        case "Tumbling Specialist": return "figure.roll"
        case "Jump Specialist": return "figure.jumprope"
        default: return "star.fill"
        }
    }

    private var groupedSkills: [AthleteSkillSection] {
        let grouped = Dictionary(grouping: rowViewModel.skillAssignments) { $0.sectionName }
        return grouped.map { sectionName, skills in
            AthleteSkillSection(
                sectionName: sectionName,
                skills: skills.sorted { $0.sectionOrder < $1.sectionOrder })
        }.sorted { $0.sectionName < $1.sectionName }
    }

    private func hitRateColor(_ hitRate: Double) -> Color {
        switch hitRate {
        case 0.9...: return .green
        case 0.75..<0.9: return .blue
        case 0.6..<0.75: return .orange
        default: return .red
        }
    }

    private func workloadColor(_ intensity: Double) -> Color {
        switch intensity {
        case 0.8...: return .red
        case 0.6..<0.8: return .orange
        case 0.4..<0.6: return .yellow
        default: return .green
        }
    }

    private func formColor(_ form: String) -> Color {
        switch form {
        case "Excellent": return .green
        case "Good": return .blue
        case "Average": return .orange
        case "Declining": return .red
        default: return .purple
        }
    }

    private func deductionColor(_ deduction: Double) -> Color {
        switch deduction {
        case 0.0..<0.1: return .green
        case 0.1..<0.25: return .orange
        default: return .red
        }
    }
}

// MARK: - Supporting Structures

private struct AthleteSkillSection {
    let sectionName: String
    let skills: [SkillAssignment]
}

// MARK: - Preview

struct AthleteAnalyticsRowView_Previews: PreviewProvider {
    static var previews: some View {
        let context = PersistenceController.preview.container.viewContext
        let athlete = Athlete(context: context)
        athlete.name = "Sarah Johnson"

        let viewModel = AthleteViewModel()

        return VStack(spacing: 16) {
            AthleteAnalyticsRowView(
                athlete: athlete, athleteViewModel: viewModel,
                rowViewModel: AthleteAnalyticsRowViewModel(
                    athlete: athlete, athleteViewModel: viewModel))
            AthleteAnalyticsRowView(
                athlete: athlete, athleteViewModel: viewModel,
                rowViewModel: AthleteAnalyticsRowViewModel(
                    athlete: athlete, athleteViewModel: viewModel))
        }
        .padding()
        .background(Color.gray.opacity(0.1))
        .environment(\.managedObjectContext, context)
        .previewLayout(.sizeThatFits)
    }
}
