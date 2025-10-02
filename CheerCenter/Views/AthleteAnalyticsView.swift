import SwiftUI
import CoreData

struct AthleteAnalyticsView: View {
    let athlete: Athlete
    @StateObject private var analyticsEngine = AthleteAnalyticsService()
    @State private var performanceProfile: AthletePerformanceProfile?
    @State private var isLoading = true
    
    var body: some View {
        NavigationView {
            ScrollView {
                if isLoading {
                    loadingView
                } else if let profile = performanceProfile {
                    analyticsContent(profile)
                } else {
                    errorView
                }
            }
            .navigationTitle("\(AthleteNameFormatter.shortName(for: athlete)) Analytics")
            .navigationBarTitleDisplayMode(.large)
            .task {
                await loadAnalytics()
            }
        }
    }
    
    // MARK: - Loading States
    
    private var loadingView: some View {
        VStack(spacing: 20) {
            ProgressView("Calculating Analytics...")
                .progressViewStyle(CircularProgressViewStyle(tint: .blue))
            Text("Analyzing performance data...")
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }
    
    private var errorView: some View {
        VStack(spacing: 20) {
            Image(systemName: "chart.bar.xaxis")
                .font(.largeTitle)
                .foregroundColor(.red)
            
            Text("Unable to Load Analytics")
                .font(.title2)
                .fontWeight(.bold)
            
            Text("There was an error calculating performance analytics. Please try again.")
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding()
    }
    
    // MARK: - Analytics Content
    
    private func analyticsContent(_ profile: AthletePerformanceProfile) -> some View {
        LazyVStack(spacing: 20) {
            // Athlete Trading Card Header
            athleteHeaderCard(profile)
            
            // Performance Overview Cards
            performanceOverviewCards(profile)
            
            // Workload Analysis
            workloadAnalysisCard(profile)
            
            // Skill Breakdown
            skillBreakdownSection(profile)
            
            // Performance Trends
            performanceTrendsCard(profile)
            
            // Competitive Metrics
            competitiveMetricsCard(profile)
        }
        .padding()
    }
    
    // MARK: - Athlete Header Card
    
    private func athleteHeaderCard(_ profile: AthletePerformanceProfile) -> some View {
        VStack(spacing: 16) {
            // Athlete Info Row
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(AthleteNameFormatter.shortName(for: athlete))
                        .font(.title)
                        .fontWeight(.bold)
                    
                    Text(profile.workload.primaryRole.rawValue)
                        .font(.headline)
                        .foregroundColor(.blue)
                    
                    Text("Team: \(athlete.team?.name ?? "Unknown")")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                VStack(spacing: 8) {
                    // Overall Rating
                    ZStack {
                        Circle()
                            .stroke(Color.gray.opacity(0.3), lineWidth: 8)
                            .frame(width: 80, height: 80)
                        
                        Circle()
                            .trim(from: 0, to: profile.overallRating / 100)
                            .stroke(ratingColor(profile.overallRating), lineWidth: 8)
                            .frame(width: 80, height: 80)
                            .rotationEffect(.degrees(-90))
                        
                        Text("\(Int(profile.overallRating))")
                            .font(.title2)
                            .fontWeight(.bold)
                    }
                    
                    Text("Overall Rating")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            // Key Stats Row
            HStack(spacing: 20) {
                statItem("Hit Rate", "\(Int(profile.performanceStats.overallHitRate * 100))%", .green)
                statItem("Attempts", "\(profile.performanceStats.totalAttempts)", .blue)
                statItem("Grade", profile.performanceStats.performanceGrade, gradeColor(profile.performanceStats.performanceGrade))
                statItem("Consistency", "\(Int(profile.performanceStats.consistency * 100))%", .orange)
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(.systemBackground))
                .shadow(color: .black.opacity(0.1), radius: 8, x: 0, y: 4)
        )
    }
    
    // MARK: - Performance Overview Cards
    
    private func performanceOverviewCards(_ profile: AthletePerformanceProfile) -> some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: 16) {
            performanceCard("Total Skills", "\(profile.workload.totalSkills)", "Skills assigned in routine", .blue)
            performanceCard("Points Contributed", String(format: "%.1f", profile.performanceStats.pointsContributed), "Estimated team points", .green)
            performanceCard("Major Faults", "\(profile.performanceStats.majorFaults)", "Critical errors to address", .red)
            performanceCard("Recent Form", profile.trendsData.recentForm.rawValue, "Current performance level", profile.trendsData.recentForm.color)
        }
    }
    
    // MARK: - Workload Analysis
    
    private func workloadAnalysisCard(_ profile: AthletePerformanceProfile) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Workload Analysis")
                .font(.title2)
                .fontWeight(.bold)
            
            // Workload Intensity Meter
            HStack {
                Text("Intensity")
                    .font(.headline)
                
                Spacer()
                
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color.gray.opacity(0.2))
                        .frame(height: 20)
                    
                    RoundedRectangle(cornerRadius: 8)
                        .fill(intensityColor(profile.workload.intensity))
                        .frame(width: 200 * profile.workload.intensity, height: 20)
                }
                .frame(width: 200)
                
                Text("\(Int(profile.workload.intensity * 100))%")
                    .font(.caption)
                    .fontWeight(.bold)
            }
            
            // Category Breakdown
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 12) {
                workloadItem("Stunts", profile.workload.stuntSkills, .purple)
                workloadItem("Tumbling", profile.workload.tumblingPasses, .orange)
                workloadItem("Jumps", profile.workload.jumpSkills, .cyan)
                workloadItem("Pyramid", profile.workload.pyramidPositions, .pink)
                workloadItem("Tosses", profile.workload.tossSkills, .yellow)
                workloadItem("Total", profile.workload.totalSkills, .blue)
            }
            
            // Assigned Roles
            if !profile.workload.assignedStunts.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Stunt Roles")
                        .font(.headline)
                    
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: 8) {
                        ForEach(profile.workload.assignedStunts.prefix(4), id: \.stuntName) { stunt in
                            roleChip(stunt.role.rawValue, stunt.stuntName)
                        }
                    }
                }
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(.systemBackground))
                .shadow(color: .black.opacity(0.1), radius: 8, x: 0, y: 4)
        )
    }
    
    // MARK: - Skill Breakdown Section
    
    private func skillBreakdownSection(_ profile: AthletePerformanceProfile) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Detailed Skill Performance")
                .font(.title2)
                .fontWeight(.bold)
            
            if !profile.skillBreakdown.stuntBreakdown.isEmpty {
                skillCategorySection("Stunts", profile.skillBreakdown.stuntBreakdown, .purple)
            }
            
            if !profile.skillBreakdown.tumblingBreakdown.isEmpty {
                skillCategorySection("Tumbling", profile.skillBreakdown.tumblingBreakdown, .orange)
            }
            
            if !profile.skillBreakdown.jumpBreakdown.isEmpty {
                skillCategorySection("Jumps", profile.skillBreakdown.jumpBreakdown, .cyan)
            }
            
            if !profile.skillBreakdown.pyramidBreakdown.isEmpty {
                skillCategorySection("Pyramid", profile.skillBreakdown.pyramidBreakdown, .pink)
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(.systemBackground))
                .shadow(color: .black.opacity(0.1), radius: 8, x: 0, y: 4)
        )
    }
    
    // MARK: - Performance Trends
    
    private func performanceTrendsCard(_ profile: AthletePerformanceProfile) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Performance Trends")
                .font(.title2)
                .fontWeight(.bold)
            
            HStack(spacing: 20) {
                trendIndicator("Improvement", profile.trendsData.improvementTrend, .green)
                trendIndicator("Consistency", profile.trendsData.consistencyTrend, .blue)
            }
            
            if !profile.trendsData.performanceOverTime.isEmpty {
                Text("Recent Sessions")
                    .font(.headline)
                
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 12) {
                    ForEach(profile.trendsData.performanceOverTime.suffix(8).reversed(), id: \.date) { dataPoint in
                        sessionDataPoint(dataPoint)
                    }
                }
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(.systemBackground))
                .shadow(color: .black.opacity(0.1), radius: 8, x: 0, y: 4)
        )
    }
    
    // MARK: - Competitive Metrics
    
    private func competitiveMetricsCard(_ profile: AthletePerformanceProfile) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Competitive Metrics")
                .font(.title2)
                .fontWeight(.bold)
            
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: 16) {
                competitiveStatCard("VALOR Rating", String(format: "%.0f", profile.competitiveMetrics.valorRating), "Overall performance score", .purple)
                competitiveStatCard("MVP Probability", "\(Int(profile.competitiveMetrics.mvpProbability * 100))%", "Likelihood of team MVP", .gold)
                competitiveStatCard("Hit Streak", "\(profile.competitiveMetrics.longestHitStreak)", "Longest consecutive hits", .green)
                competitiveStatCard("Clutch Rating", String(format: "%.0f", profile.competitiveMetrics.clutchRating), "High-pressure performance", .red)
            }
            
            // Season Totals
            VStack(alignment: .leading, spacing: 8) {
                Text("Season Totals")
                    .font(.headline)
                
                HStack {
                    seasonTotal("Attempts", profile.competitiveMetrics.seasonAttempts)
                    Spacer()
                    seasonTotal("Hits", profile.competitiveMetrics.seasonHits)
                    Spacer()
                    seasonTotal("Deductions", String(format: "%.1f", profile.competitiveMetrics.seasonDeductions))
                }
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(.systemBackground))
                .shadow(color: .black.opacity(0.1), radius: 8, x: 0, y: 4)
        )
    }
    
    // MARK: - Helper Views
    
    private func statItem(_ title: String, _ value: String, _ color: Color) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.title3)
                .fontWeight(.bold)
                .foregroundColor(color)
            
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }
    
    private func performanceCard(_ title: String, _ value: String, _ subtitle: String, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.headline)
                .foregroundColor(.primary)
            
            Text(value)
                .font(.title)
                .fontWeight(.bold)
                .foregroundColor(color)
            
            Text(subtitle)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(.secondarySystemBackground))
        )
    }
    
    private func workloadItem(_ title: String, _ count: Int, _ color: Color) -> some View {
        VStack(spacing: 4) {
            Text("\(count)")
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(color)
            
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(color.opacity(0.1))
        )
    }
    
    private func roleChip(_ role: String, _ skillName: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(role)
                .font(.caption)
                .fontWeight(.bold)
                .foregroundColor(.white)
            
            Text(skillName)
                .font(.caption2)
                .foregroundColor(.white.opacity(0.8))
                .lineLimit(1)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(Color.purple)
        )
    }
    
    private func skillCategorySection(_ title: String, _ skills: [SkillPerformanceDetail], _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(title)
                    .font(.headline)
                    .foregroundColor(color)
                
                Spacer()
                
                Text("\(skills.count) skills")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 1), spacing: 8) {
                ForEach(skills.prefix(5)) { skill in
                    skillDetailRow(skill)
                }
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(color.opacity(0.05))
        )
    }
    
    private func skillDetailRow(_ skill: SkillPerformanceDetail) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(skill.skillName)
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                Text(skill.difficulty)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 2) {
                Text("\(Int(skill.hitRate * 100))%")
                    .font(.subheadline)
                    .fontWeight(.bold)
                    .foregroundColor(skill.status.color)
                
                Text("\(skill.hits)/\(skill.attempts)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Circle()
                .fill(skill.status.color)
                .frame(width: 8, height: 8)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(Color(.tertiarySystemBackground))
        )
    }
    
    private func trendIndicator(_ title: String, _ value: Double, _ color: Color) -> some View {
        VStack(spacing: 8) {
            HStack {
                Text(title)
                    .font(.subheadline)
                
                Spacer()
                
                Image(systemName: value > 0 ? "arrow.up.right" : value < 0 ? "arrow.down.right" : "arrow.right")
                    .foregroundColor(value > 0 ? .green : value < 0 ? .red : .gray)
            }
            
            ProgressView(value: abs(value))
                .progressViewStyle(LinearProgressViewStyle(tint: color))
        }
    }
    
    private func sessionDataPoint(_ dataPoint: PerformanceDataPoint) -> some View {
        VStack(spacing: 4) {
            Text("\(Int(dataPoint.hitRate * 100))%")
                .font(.caption)
                .fontWeight(.bold)
                .foregroundColor(hitRateColor(dataPoint.hitRate))
            
            Text(dataPoint.date, style: .date)
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(Color(.quaternarySystemFill))
        )
    }
    
    private func competitiveStatCard(_ title: String, _ value: String, _ subtitle: String, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.subheadline)
                .fontWeight(.medium)
            
            Text(value)
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(color)
            
            Text(subtitle)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(.secondarySystemBackground))
        )
    }
    
    private func seasonTotal(_ title: String, _ value: Any) -> some View {
        VStack(spacing: 2) {
            Text(verbatim: "\(value)")
                .font(.headline)
                .fontWeight(.bold)
            
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }
    
    // MARK: - Helper Functions
    
    private func loadAnalytics() async {
        isLoading = true
        performanceProfile = await analyticsEngine.generatePerformanceProfile(for: athlete)
        isLoading = false
    }
    
    private func ratingColor(_ rating: Double) -> Color {
        switch rating {
        case 80...: return .green
        case 60..<80: return .blue
        case 40..<60: return .orange
        default: return .red
        }
    }
    
    private func gradeColor(_ grade: String) -> Color {
        switch grade.prefix(1) {
        case "A": return .green
        case "B": return .blue
        case "C": return .orange
        case "D": return .red
        default: return .purple
        }
    }
    
    private func intensityColor(_ intensity: Double) -> Color {
        switch intensity {
        case 0.8...: return .red
        case 0.6..<0.8: return .orange
        case 0.4..<0.6: return .yellow
        default: return .green
        }
    }
    
    private func hitRateColor(_ hitRate: Double) -> Color {
        switch hitRate {
        case 0.8...: return .green
        case 0.6..<0.8: return .blue
        case 0.4..<0.6: return .orange
        default: return .red
        }
    }
}

// MARK: - Extensions

extension Color {
    static let gold = Color(red: 1.0, green: 0.84, blue: 0.0)
}

// MARK: - Preview

struct AthleteAnalyticsView_Previews: PreviewProvider {
    static var previews: some View {
        let context = PersistenceController.preview.container.viewContext
        let athlete = Athlete(context: context)
        athlete.name = "Sarah Johnson"
        
        return AthleteAnalyticsView(athlete: athlete)
    }
}
