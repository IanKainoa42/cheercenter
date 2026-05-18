//
//  AthleteHeaderCard.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/5/25.
//

import SwiftUI

struct AthleteHeaderCard: View {
    let athlete: Athlete
    let profile: AthletePerformanceProfile

    var body: some View {
        VStack(spacing: 16) {
            // Athlete Info Row
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(AthleteNameFormatter.shortName(for: athlete))
                        .font(.title)
                        .fontWeight(.bold)
                        .accessibilityAddTraits(.isHeader)
                    
                    Text(profile.workload.primaryRole.rawValue)
                        .font(.headline)
                        .foregroundColor(AppConfiguration.Colors.info)
                    
                    Text("Team: \(athlete.team?.name ?? "Unknown")")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                VStack(spacing: 8) {
                    // Overall Rating
                    ZStack {
                        Circle()
                            .stroke(AppConfiguration.Colors.tertiaryBackground, lineWidth: 8)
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
            
            // Practice Session Summary
            if profile.performanceStats.runThruCount > 0 {
                HStack(spacing: 4) {
                    Text("\(profile.performanceStats.runThruCount)")
                        .fontWeight(.semibold)
                        .foregroundColor(AppConfiguration.Colors.info)
                    Text("sessions")
                        .foregroundColor(.secondary)
                    Text("×")
                        .foregroundColor(.secondary)
                    Text("\(profile.workload.totalSkills)")
                        .fontWeight(.semibold)
                        .foregroundColor(AppConfiguration.Colors.info)
                    Text("skills")
                        .foregroundColor(.secondary)
                    Text("=")
                        .foregroundColor(.secondary)
                    Text("\(profile.performanceStats.totalAttempts)")
                        .fontWeight(.semibold)
                        .foregroundColor(AppConfiguration.Colors.success)
                    Text("attempts")
                        .foregroundColor(.secondary)
                }
                .font(.subheadline)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: AppConfiguration.UI.smallCornerRadius)
                        .fill(AppConfiguration.Colors.secondaryBackground)
                )
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(profile.performanceStats.runThruCount) sessions, \(profile.workload.totalSkills) skills, \(profile.performanceStats.totalAttempts) attempts")
            }

            // Key Stats Row
            HStack(spacing: 20) {
                StatItem(
                    title: "Hit Rate",
                    value: "\(Int(profile.performanceStats.overallHitRate * 100))%",
                    color: AppConfiguration.Colors.success
                )
                StatItem(
                    title: "Attempts",
                    value: "\(profile.performanceStats.totalAttempts)",
                    color: AppConfiguration.Colors.info
                )
                StatItem(
                    title: "Grade",
                    value: profile.performanceStats.performanceGrade,
                    color: gradeColor(profile.performanceStats.performanceGrade)
                )
                StatItem(
                    title: "Consistency",
                    value: "\(Int(profile.performanceStats.consistency * 100))%",
                    color: AppConfiguration.Colors.warning
                )
            }
        }
        .padding(AppConfiguration.UI.cardPadding)
        .background(
            RoundedRectangle(cornerRadius: AppConfiguration.UI.mediumCornerRadius)
                .fill(AppConfiguration.Colors.cardBackground)
                .shadow(color: AppConfiguration.UI.Shadow.color, radius: AppConfiguration.UI.Shadow.largeRadius, x: AppConfiguration.UI.Shadow.largeX, y: AppConfiguration.UI.Shadow.largeY)
        )
    }

    private func ratingColor(_ rating: Double) -> Color {
        switch rating {
        case 80...:
            return AppConfiguration.Colors.success
        case 60..<80:
            return AppConfiguration.Colors.info
        case 40..<60:
            return AppConfiguration.Colors.warning
        default:
            return AppConfiguration.Colors.error
        }
    }
    
    private func gradeColor(_ grade: String) -> Color {
        switch grade.prefix(1) {
        case "A":
            return AppConfiguration.Colors.success
        case "B":
            return AppConfiguration.Colors.info
        case "C":
            return AppConfiguration.Colors.warning
        case "D":
            return AppConfiguration.Colors.error
        default:
            return AppConfiguration.Colors.accent
        }
    }
}

private struct StatItem: View {
    let title: String
    let value: String
    let color: Color

    var body: some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.title3)
                .fontWeight(.bold)
                .foregroundColor(color)
            
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title): \(value)")
    }
}
