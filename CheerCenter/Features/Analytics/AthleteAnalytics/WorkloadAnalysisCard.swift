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
        VStack(alignment: .leading, spacing: AppConfiguration.UI.mediumPadding) {
            Text("Workload Analysis")
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(AppConfiguration.Colors.text)
            
            // Workload Intensity Meter
            HStack {
                Text("Intensity")
                    .font(.headline)
                    .foregroundColor(AppConfiguration.Colors.text)
                
                Spacer()
                
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: AppConfiguration.UI.smallCornerRadius)
                        .fill(AppConfiguration.Colors.tertiaryBackground)
                        .frame(height: 20)
                    
                    RoundedRectangle(cornerRadius: AppConfiguration.UI.smallCornerRadius)
                        .fill(intensityColor(profile.workload.intensity))
                        .frame(width: 200 * profile.workload.intensity, height: 20)
                }
                .frame(width: 200)
                .accessibilityHidden(true)
                
                Text("\(Int(profile.workload.intensity * 100))%")
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundColor(AppConfiguration.Colors.text)
            }
            .accessibilityElement(children: .combine)
            .accessibilityValue("\(Int(profile.workload.intensity * 100)) percent")
            
            // Category Breakdown
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: AppConfiguration.UI.mediumCornerRadius) {
                WorkloadItem(title: "Stunts", count: profile.workload.stuntSkills, color: AppConfiguration.Colors.accent)
                WorkloadItem(title: "Tumbling", count: profile.workload.tumblingPasses, color: AppConfiguration.Colors.warning)
                WorkloadItem(title: "Jumps", count: profile.workload.jumpSkills, color: AppConfiguration.Colors.info)
                WorkloadItem(title: "Pyramid", count: profile.workload.pyramidPositions, color: AppConfiguration.Colors.accent) // Using accent for pyramid as pink/purple
                WorkloadItem(title: "Tosses", count: profile.workload.tossSkills, color: AppConfiguration.Colors.gold)
                WorkloadItem(title: "Total", count: profile.workload.totalSkills, color: AppConfiguration.Colors.info)
            }
            
            // Assigned Roles
            if !profile.workload.assignedStunts.isEmpty {
                VStack(alignment: .leading, spacing: AppConfiguration.UI.smallPadding) {
                    Text("Stunt Roles")
                        .font(.headline)
                        .foregroundColor(AppConfiguration.Colors.text)
                    
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: AppConfiguration.UI.smallPadding) {
                        ForEach(profile.workload.assignedStunts.prefix(4), id: \.stuntName) { stunt in
                            RoleChip(role: stunt.role.rawValue, skillName: stunt.stuntName)
                        }
                    }
                }
            }
        }
        .padding(AppConfiguration.UI.cardPadding)
        .background(
            RoundedRectangle(cornerRadius: AppConfiguration.UI.largeCornerRadius)
                .fill(AppConfiguration.Colors.cardBackground)
                .shadow(color: AppConfiguration.UI.Shadow.color, radius: AppConfiguration.UI.Shadow.largeRadius, x: AppConfiguration.UI.Shadow.largeX, y: AppConfiguration.UI.Shadow.largeY)
        )
    }

    private func intensityColor(_ intensity: Double) -> Color {
        switch intensity {
        case 0.8...:
            return AppConfiguration.Colors.error
        case 0.6..<0.8:
            return AppConfiguration.Colors.warning
        case 0.4..<0.6:
            return AppConfiguration.Colors.gold
        default:
            return AppConfiguration.Colors.success
        }
    }
}

private struct WorkloadItem: View {
    let title: String
    let count: Int
    let color: Color

    var body: some View {
        VStack(spacing: AppConfiguration.UI.smallPadding / 2) {
            Text("\(count)")
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(color)
            
            Text(title)
                .font(.caption)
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
}

private struct RoleChip: View {
    let role: String
    let skillName: String

    var body: some View {
        VStack(alignment: .leading, spacing: AppConfiguration.UI.smallPadding / 4) {
            Text(role)
                .font(.caption)
                .fontWeight(.bold)
                .foregroundColor(.white)
            
            Text(skillName)
                .font(.caption2)
                .foregroundColor(.white.opacity(0.8))
                .lineLimit(1)
        }
        .padding(.horizontal, AppConfiguration.UI.smallPadding)
        .padding(.vertical, AppConfiguration.UI.smallPadding / 2)
        .background(
            RoundedRectangle(cornerRadius: AppConfiguration.UI.smallCornerRadius)
                .fill(AppConfiguration.Colors.accent)
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(role) for \(skillName)")
    }
}
