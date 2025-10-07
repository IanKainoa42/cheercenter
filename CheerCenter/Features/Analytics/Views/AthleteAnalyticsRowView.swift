import SwiftUI
import CoreData

/// Enhanced athlete row view with comprehensive analytics integration
struct AthleteAnalyticsRowView: View {
    let athlete: Athlete
    @ObservedObject var athleteViewModel: AthleteViewModel
    @State private var isExpanded = false
    @State private var showingFullAnalytics = false
    
    private var athleteName: String {
        AthleteNameFormatter.shortName(for: athlete)
    }
    
    // Real analytics data using AthleteViewModel methods
    private var quickStats: AthleteQuickStats {
        athleteViewModel.getPerformanceSummary(for: athlete)
    }
    
    private var primaryRole: String {
        athleteViewModel.getPrimaryRole(for: athlete)
    }
    
    private var workloadIntensity: Double {
        athleteViewModel.getWorkloadIntensity(for: athlete)
    }
    
    private var topSkills: [TopSkillPerformance] {
        athleteViewModel.getTopPerformingSkills(for: athlete, limit: 3)
    }
    
    private var improvementSkills: [TopSkillPerformance] {
        athleteViewModel.getSkillsNeedingImprovement(for: athlete, limit: 2)
    }
    
    // Traditional skill stats for backward compatibility
    private var skillStats: AthleteSkillStats {
        athleteViewModel.getSkillAssignmentStats(for: athlete)
    }
    
    private var skillAssignments: [SkillAssignment] {
        athleteViewModel.getSkillAssignments(for: athlete)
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
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(.secondarySystemBackground))
                .shadow(color: .black.opacity(0.05), radius: 2, x: 0, y: 1)
        )
        .onTapGesture {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                isExpanded.toggle()
            }
        }
        .sheet(isPresented: $showingFullAnalytics) {
            // This would show the full AthleteAnalyticsView
            NavigationView {
                VStack {
                    Text("Full Analytics for \(athleteName)")
                        .font(.title)
                        .padding()
                    
                    Text("This would show the complete AthleteAnalyticsView")
                        .foregroundColor(.secondary)
                        .padding()
                    
                    Spacer()
                    
                    Button("Close") {
                        showingFullAnalytics = false
                    }
                    .buttonStyle(.borderedProminent)
                    .padding()
                }
                .navigationTitle("Analytics")
                .navigationBarTitleDisplayMode(.inline)
            }
        }
    }
    
    // MARK: - Main Row
    
    private var mainAthleteRow: some View {
        HStack(spacing: 12) {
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
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(gradeColor)
                        .foregroundColor(.white)
                        .clipShape(Capsule())
                }
                
                // Role and quick metrics
                HStack(spacing: 16) {
                    Label(primaryRole, systemImage: roleIcon(primaryRole))
                        .font(.caption)
                        .foregroundColor(.blue)
                    
                    if quickStats.totalAttempts > 0 {
                        Label(quickStats.hitRatePercentage, systemImage: "target")
                            .font(.caption)
                            .foregroundColor(hitRateColor(quickStats.hitRate))
                    }
                    
                    if workloadIntensity > 0 {
                        Label("Load: \(Int(workloadIntensity * 100))%", systemImage: "gauge")
                            .font(.caption)
                            .foregroundColor(workloadColor(workloadIntensity))
                    }
                    
                    Spacer()
                }
                
                // Quick performance indicators
                if quickStats.totalAttempts > 0 {
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Form")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                            Text(quickStats.recentForm)
                                .font(.caption.weight(.medium))
                                .foregroundColor(formColor(quickStats.recentForm))
                        }
                        
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Attempts")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                            Text("\(quickStats.totalAttempts)")
                                .font(.caption.weight(.medium))
                                .foregroundColor(.primary)
                        }
                        
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Avg Deduction")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                            Text(quickStats.formattedDeduction)
                                .font(.caption.weight(.medium))
                                .foregroundColor(deductionColor(quickStats.averageDeduction))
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
                
                Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }
    
    // MARK: - Expanded Analytics View
    
    private var expandedAnalyticsView: some View {
        VStack(alignment: .leading, spacing: 16) {
            Divider()
                .padding(.horizontal, 16)
            
            // Performance highlights
            VStack(alignment: .leading, spacing: 12) {
                Text("Performance Highlights")
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(.primary)
                    .padding(.horizontal, 16)
                
                if !topSkills.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Top Performing Skills")
                            .font(.caption.weight(.medium))
                            .foregroundColor(.green)
                            .padding(.horizontal, 16)
                        
                        ForEach(topSkills) { skill in
                            skillPerformanceRow(skill, color: .green)
                        }
                    }
                }
                
                if !improvementSkills.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Needs Improvement")
                            .font(.caption.weight(.medium))
                            .foregroundColor(.orange)
                            .padding(.horizontal, 16)
                        
                        ForEach(improvementSkills) { skill in
                            skillPerformanceRow(skill, color: .orange)
                        }
                    }
                }
            }
            
            // Workload breakdown
            if skillStats.hasSkills {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Skill Assignments")
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(.primary)
                        .padding(.horizontal, 16)
                    
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 8) {
                        workloadCard("Stunts", stuntCount, .purple)
                        workloadCard("Tumbling", tumblingCount, .orange)
                        workloadCard("Jumps", jumpCount, .cyan)
                    }
                    .padding(.horizontal, 16)
                }
            }
            
            // Traditional skill details for backward compatibility
            if skillStats.hasSkills {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Detailed Skills")
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(.primary)
                        .padding(.horizontal, 16)
                    
                    ForEach(groupedSkills, id: \.sectionName) { section in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(section.sectionName)
                                .font(.caption.weight(.semibold))
                                .foregroundColor(.blue)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 2)
                                .background(Color.blue.opacity(0.1))
                                .cornerRadius(4)
                                .padding(.horizontal, 16)
                            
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
                                            .background(difficultyColor(for: skill.difficulty))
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
        .padding(.bottom, 16)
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
        .padding(.horizontal, 16)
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
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(color.opacity(0.1))
        )
    }
    
    // MARK: - Computed Properties and Helpers
    
    private var performanceGradient: LinearGradient {
        let colors: [Color]
        switch quickStats.recentForm {
        case "Excellent": colors = [.green, .blue]
        case "Good": colors = [.blue, .cyan]
        case "Average": colors = [.orange, .yellow]
        case "Declining": colors = [.orange, .red]
        default: colors = [.red, .purple]
        }
        return LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing)
    }
    
    private var performanceGrade: String {
        let hitRate = quickStats.hitRate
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
        skillStats.totalSkills
    }
    
    private var stuntCount: Int {
        skillAssignments.filter { OfficialSkillsData.shared.isStuntSkill($0.skillName) }.count
    }
    
    private var tumblingCount: Int {
        skillAssignments.filter { OfficialSkillsData.shared.isTumblingSkill($0.skillName) }.count
    }
    
    private var jumpCount: Int {
        skillAssignments.filter { OfficialSkillsData.shared.isJumpSkill($0.skillName) }.count
    }
    
    private func roleIcon(_ role: String) -> String {
        switch role {
        case "Stunt Specialist": return "person.2.fill"
        case "Tumbling Specialist": return "figure.roll"
        case "Jump Specialist": return "figure.jumprope"
        default: return "star.fill"
        }
    }
    
    
    private var groupedSkills: [SkillSection] {
        let grouped = Dictionary(grouping: skillAssignments) { $0.sectionName }
        return grouped.map { sectionName, skills in
            SkillSection(sectionName: sectionName, skills: skills.sorted { $0.sectionOrder < $1.sectionOrder })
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
    
    private func difficultyColor(for difficulty: String) -> Color {
        switch difficulty {
        case "Level Appropriate": return .green
        case "Advanced Level Appropriate": return .orange
        case "Elite Level Appropriate": return .red
        default: return .gray
        }
    }
}

// MARK: - Supporting Structures

private struct SkillSection {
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
            AthleteAnalyticsRowView(athlete: athlete, athleteViewModel: viewModel)
            AthleteAnalyticsRowView(athlete: athlete, athleteViewModel: viewModel)
        }
        .padding()
        .background(Color(.systemGroupedBackground))
        .previewLayout(.sizeThatFits)
    }
}
