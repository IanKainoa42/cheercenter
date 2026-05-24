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
        Button(action: {
            if isMultiSelectMode {
                onToggleSelection?()
            } else {
                withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                    isExpanded.toggle()
                }
            }
        }) {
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
                RoundedRectangle(cornerRadius: AppConfiguration.UI.mediumCornerRadius)
                    .fill(
                        isSelected && isMultiSelectMode
                            ? AppConfiguration.Colors.primary.opacity(0.1) : .clear
                    )
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: AppConfiguration.UI.mediumCornerRadius))
                    .shadow(color: AppConfiguration.UI.Shadow.color, radius: AppConfiguration.UI.Shadow.radius, x: AppConfiguration.UI.Shadow.x, y: AppConfiguration.UI.Shadow.y)
            )
        }
        .buttonStyle(.plain)
        .accessibilityValue(isExpanded ? "Expanded" : "Collapsed")
        .accessibilityHint(isMultiSelectMode ? "Toggles selection" : "Expands analytics details")
        .accessibilityAddTraits(isMultiSelectMode ? (isSelected ? [.isButton, .isSelected] : [.isButton]) : [.isButton])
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
        HStack(spacing: AppConfiguration.UI.mediumCornerRadius) {
            // Selection indicator
            if isMultiSelectMode {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundColor(isSelected ? AppConfiguration.Colors.primary : AppConfiguration.Colors.tertiaryText)
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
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
                        .foregroundColor(AppConfiguration.Colors.text)

                    Spacer()

                    // Performance grade badge
                    Text(performanceGrade)
                        .font(.caption.weight(.bold))
                        .padding(.horizontal, AppConfiguration.UI.smallPadding)
                        .padding(.vertical, AppConfiguration.UI.smallPadding / 2)
                        .background(gradeColor)
                        .foregroundColor(.white)
                        .clipShape(Capsule())
                }

                // Role and quick metrics
                HStack(spacing: AppConfiguration.UI.mediumPadding) {
                    Label(rowViewModel.primaryRole, systemImage: roleIcon(rowViewModel.primaryRole))
                        .font(.caption)
                        .foregroundColor(AppConfiguration.Colors.info)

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
                    HStack(spacing: AppConfiguration.UI.mediumCornerRadius) {
                        VStack(alignment: .leading, spacing: AppConfiguration.UI.smallPadding / 4) {
                            Text("Form")
                                .font(.caption2)
                                .foregroundColor(AppConfiguration.Colors.secondaryText)
                            Text(rowViewModel.quickStats.recentForm.rawValue)
                                .font(.caption.weight(.medium))
                                .foregroundColor(formColor(rowViewModel.quickStats.recentForm))
                        }

                        VStack(alignment: .leading, spacing: AppConfiguration.UI.smallPadding / 4) {
                            Text("Attempts")
                                .font(.caption2)
                                .foregroundColor(AppConfiguration.Colors.secondaryText)
                            Text("\(rowViewModel.quickStats.totalAttempts)")
                                .font(.caption.weight(.medium))
                                .foregroundColor(AppConfiguration.Colors.text)
                        }

                        VStack(alignment: .leading, spacing: AppConfiguration.UI.smallPadding / 4) {
                            Text("Avg Deduction")
                                .font(.caption2)
                                .foregroundColor(AppConfiguration.Colors.secondaryText)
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
            VStack(spacing: AppConfiguration.UI.smallPadding) {
                Button(action: {
                    showingFullAnalytics = true
                }) {
                    Image(systemName: "chart.bar.xaxis")
                        .font(.title3)
                        .foregroundColor(AppConfiguration.Colors.info)
                }
                .accessibilityLabel("View analytics for \(athleteName)")

                Button(action: {
                    showingAddSkill = true
                }) {
                    Image(systemName: "plus.circle.fill")
                        .font(.title3)
                        .foregroundColor(AppConfiguration.Colors.info)
                }
                .accessibilityLabel("Add skill to \(athleteName)")

                Button(action: {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                        isExpanded.toggle()
                    }
                }) {
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .font(.caption)
                        .foregroundColor(AppConfiguration.Colors.secondaryText)
                        .frame(minWidth: 44, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityValue(isExpanded ? "Expanded" : "Collapsed")
                .accessibilityLabel(isExpanded ? "Collapse \(athleteName) analytics" : "Expand \(athleteName) analytics")
            }
        }
        .padding(AppConfiguration.UI.cardPadding)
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
            VStack(alignment: .leading, spacing: AppConfiguration.UI.mediumCornerRadius) {
                Text("Performance Highlights")
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(AppConfiguration.Colors.text)
                    .padding(.horizontal, AppConfiguration.UI.mediumPadding)

                if !rowViewModel.topSkills.isEmpty {
                    VStack(alignment: .leading, spacing: AppConfiguration.UI.smallPadding) {
                        Text("Top Performing Skills")
                            .font(.caption.weight(.medium))
                            .foregroundColor(AppConfiguration.Colors.success)
                            .padding(.horizontal, AppConfiguration.UI.mediumPadding)

                        ForEach(rowViewModel.topSkills) { skill in
                            skillPerformanceRow(skill, color: AppConfiguration.Colors.success)
                        }
                    }
                }

                if !rowViewModel.improvementSkills.isEmpty {
                    VStack(alignment: .leading, spacing: AppConfiguration.UI.smallPadding) {
                        Text("Needs Improvement")
                            .font(.caption.weight(.medium))
                            .foregroundColor(AppConfiguration.Colors.warning)
                            .padding(.horizontal, AppConfiguration.UI.mediumPadding)

                        ForEach(rowViewModel.improvementSkills) { skill in
                            skillPerformanceRow(skill, color: AppConfiguration.Colors.warning)
                        }
                    }
                }
            }

            // Workload breakdown
            if rowViewModel.skillStats.hasSkills {
                VStack(alignment: .leading, spacing: AppConfiguration.UI.mediumCornerRadius) {
                    Text("Skill Assignments")
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(AppConfiguration.Colors.text)
                        .padding(.horizontal, AppConfiguration.UI.mediumPadding)

                    LazyVGrid(
                        columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: AppConfiguration.UI.smallPadding
                    ) {
                        workloadCard("Stunts", stuntCount, AppConfiguration.Colors.accent)
                        workloadCard("Tumbling", tumblingCount, AppConfiguration.Colors.warning)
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
                        .foregroundColor(AppConfiguration.Colors.text)
                        .padding(.horizontal, AppConfiguration.UI.mediumPadding)

                    ForEach(groupedSkills, id: \.sectionName) { section in
                        VStack(alignment: .leading, spacing: AppConfiguration.UI.smallPadding / 2) {
                            Text(section.sectionName)
                                .font(.caption.weight(.semibold))
                                .foregroundColor(AppConfiguration.Colors.info)
                                .padding(.horizontal, AppConfiguration.UI.smallPadding)
                                .padding(.vertical, AppConfiguration.UI.smallPadding / 4)
                                .background(AppConfiguration.Colors.info.opacity(0.1))
                                .cornerRadius(AppConfiguration.UI.smallCornerRadius / 2)
                                .padding(.horizontal, AppConfiguration.UI.mediumPadding)

                            ForEach(section.skills) { skill in
                                HStack {
                                    Text(skill.skillName)
                                        .font(.caption)
                                        .foregroundColor(AppConfiguration.Colors.text)

                                    Spacer()

                                    HStack(spacing: AppConfiguration.UI.smallPadding / 2) {
                                        DifficultyBadge(difficulty: skill.difficulty)

                                        if skill.isSequence {
                                            Image(systemName: "arrow.triangle.2.circlepath")
                                                .font(.caption2)
                                                .foregroundColor(AppConfiguration.Colors.warning)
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
                .foregroundColor(AppConfiguration.Colors.text)

            Spacer()

            Text(skill.hitRatePercentage)
                .font(.caption.weight(.medium))
                .foregroundColor(color)

            Text("(\(skill.hits)/\(skill.attempts))")
                .font(.caption2)
                .foregroundColor(AppConfiguration.Colors.secondaryText)
        }
        .padding(.horizontal, AppConfiguration.UI.mediumPadding)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(skill.skillName): \(skill.hitRatePercentage), \(skill.hits) out of \(skill.attempts)")
    }

    private func workloadCard(_ title: String, _ count: Int, _ color: Color) -> some View {
        VStack(spacing: AppConfiguration.UI.smallPadding / 2) {
            Text("\(count)")
                .font(.title3.weight(.bold))
                .foregroundColor(color)

            Text(title)
                .font(.caption2)
                .foregroundColor(AppConfiguration.Colors.secondaryText)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, AppConfiguration.UI.smallPadding)
        .background(
            RoundedRectangle(cornerRadius: AppConfiguration.UI.smallCornerRadius)
                .fill(color.opacity(0.1))
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title): \(count)")
    }

    // MARK: - Computed Properties and Helpers

    private var performanceGradient: LinearGradient {
        let colors: [Color]
        switch rowViewModel.quickStats.recentForm {
        case .excellent: colors = [AppConfiguration.Colors.success, AppConfiguration.Colors.info]
        case .good: colors = [AppConfiguration.Colors.info, .cyan]
        case .average: colors = [AppConfiguration.Colors.warning, .yellow]
        case .concerningDecline: colors = [AppConfiguration.Colors.warning, AppConfiguration.Colors.error]
        default: colors = [AppConfiguration.Colors.error, AppConfiguration.Colors.accent]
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
        case "A": return AppConfiguration.Colors.success
        case "B": return AppConfiguration.Colors.info
        case "C": return AppConfiguration.Colors.warning
        case "D": return AppConfiguration.Colors.error
        default: return AppConfiguration.Colors.accent
        }
    }

    private var athleteSkillCount: Int {
        rowViewModel.skillStats.totalSkills
    }

    private var stuntCount: Int {
        rowViewModel.skillAssignments.lazy.filter {
            OfficialSkillsData.shared.isStuntSkillName($0.skillName)
        }.count
    }

    private var tumblingCount: Int {
        rowViewModel.skillAssignments.lazy.filter {
            OfficialSkillsData.shared.isTumblingSkillName($0.skillName)
        }.count
    }

    private var jumpCount: Int {
        rowViewModel.skillAssignments.lazy.filter {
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
        // ⚡ Bolt: Single pass aggregation instead of Dictionary(grouping:) + array mapping
        var grouped: [String: [SkillAssignment]] = [:]
        for assignment in rowViewModel.skillAssignments {
            grouped[assignment.sectionName, default: []].append(assignment)
        }
        return grouped.map { sectionName, skills in
            AthleteSkillSection(
                sectionName: sectionName,
                skills: skills.sorted { $0.sectionOrder < $1.sectionOrder })
        }.sorted { $0.sectionName < $1.sectionName }
    }

    private func hitRateColor(_ hitRate: Double) -> Color {
        switch hitRate {
        case 0.9...: return AppConfiguration.Colors.success
        case 0.75..<0.9: return AppConfiguration.Colors.info
        case 0.6..<0.75: return AppConfiguration.Colors.warning
        default: return AppConfiguration.Colors.error
        }
    }

    private func workloadColor(_ intensity: Double) -> Color {
        switch intensity {
        case 0.8...: return AppConfiguration.Colors.error
        case 0.6..<0.8: return AppConfiguration.Colors.warning
        case 0.4..<0.6: return .yellow
        default: return AppConfiguration.Colors.success
        }
    }

    private func formColor(_ form: RecentFormStatus) -> Color {
        switch form {
        case .excellent: return AppConfiguration.Colors.success
        case .good: return AppConfiguration.Colors.info
        case .average: return AppConfiguration.Colors.warning
        case .concerningDecline: return AppConfiguration.Colors.error
        default: return AppConfiguration.Colors.accent
        }
    }

    private func deductionColor(_ deduction: Double) -> Color {
        switch deduction {
        case 0.0..<0.1: return AppConfiguration.Colors.success
        case 0.1..<0.25: return AppConfiguration.Colors.warning
        default: return AppConfiguration.Colors.error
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

        return VStack(spacing: AppConfiguration.UI.mediumPadding) {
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
        .background(AppConfiguration.Colors.tertiaryBackground)
        .environment(\.managedObjectContext, context)
        .previewLayout(.sizeThatFits)
    }
}
