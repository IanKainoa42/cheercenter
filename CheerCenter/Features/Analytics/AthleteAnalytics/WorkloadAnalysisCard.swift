//
//  WorkloadAnalysisCard.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/5/25.
//

import SwiftUI

struct WorkloadAnalysisCard: View {
    let profile: AthletePerformanceProfile

    var body: some View {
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
                WorkloadItem(title: "Stunts", count: profile.workload.stuntSkills, color: .purple)
                WorkloadItem(title: "Tumbling", count: profile.workload.tumblingPasses, color: .orange)
                WorkloadItem(title: "Jumps", count: profile.workload.jumpSkills, color: .cyan)
                WorkloadItem(title: "Pyramid", count: profile.workload.pyramidPositions, color: .pink)
                WorkloadItem(title: "Tosses", count: profile.workload.tossSkills, color: .yellow)
                WorkloadItem(title: "Total", count: profile.workload.totalSkills, color: .blue)
            }
            
            // Assigned Roles
            if !profile.workload.assignedStunts.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Stunt Roles")
                        .font(.headline)
                    
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: 8) {
                        ForEach(profile.workload.assignedStunts.prefix(4), id: \.stuntName) { stunt in
                            RoleChip(role: stunt.role.rawValue, skillName: stunt.stuntName)
                        }
                    }
                }
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: AppConfiguration.UI.largeCardCornerRadius)
                .fill(AppConfiguration.Colors.cardBackground)
                .shadow(color: AppConfiguration.UI.Shadow.color, radius: AppConfiguration.UI.Shadow.largeRadius, x: AppConfiguration.UI.Shadow.largeX, y: AppConfiguration.UI.Shadow.largeY)
        )
    }

    private func intensityColor(_ intensity: Double) -> Color {
        switch intensity {
        case 0.8...:
            return .red
        case 0.6..<0.8:
            return .orange
        case 0.4..<0.6:
            return .yellow
        default:
            return .green
        }
    }
}

private struct WorkloadItem: View {
    let title: String
    let count: Int
    let color: Color

    var body: some View {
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
}

private struct RoleChip: View {
    let role: String
    let skillName: String

    var body: some View {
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
}
