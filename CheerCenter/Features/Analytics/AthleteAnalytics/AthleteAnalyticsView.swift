//
//  AthleteAnalyticsView.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/5/25.
//

import CoreData
import SwiftUI

struct AthleteAnalyticsView: View {
    let athlete: Athlete
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var context
    @StateObject private var analyticsEngine: AthleteAnalyticsService
    @State private var performanceProfile: AthletePerformanceProfile?
    @State private var isLoading = true

    init(athlete: Athlete, context: NSManagedObjectContext) {
        self.athlete = athlete
        _analyticsEngine = StateObject(wrappedValue: AthleteAnalyticsService(context: context))
    }

    var body: some View {
        NavigationStack {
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
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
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
}

// MARK: - Preview

struct AthleteAnalyticsView_Previews: PreviewProvider {
    static var previews: some View {
        let context = PersistenceController.preview.container.viewContext
        let athlete = Athlete(context: context)
        athlete.name = "Sarah Johnson"

        return AthleteAnalyticsView(athlete: athlete, context: context)
    }
}
