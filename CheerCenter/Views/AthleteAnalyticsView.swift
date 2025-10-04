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
            AthleteHeaderCard(athlete: athlete, profile: profile)
            
            // Performance Overview Cards
            PerformanceOverviewCards(profile: profile)
            
            // Workload Analysis
            WorkloadAnalysisCard(profile: profile)
            
            // Skill Breakdown
            SkillBreakdownSection(profile: profile)
            
            // Performance Trends
            PerformanceTrendsCard(profile: profile)
            
            // Competitive Metrics
            CompetitiveMetricsCard(profile: profile)
        }
        .padding()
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
