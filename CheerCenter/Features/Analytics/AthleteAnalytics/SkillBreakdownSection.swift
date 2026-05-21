//
//  SkillBreakdownSection.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/5/25.
//

import SwiftUI

struct SkillBreakdownSection: View {
    let profile: AthletePerformanceProfile

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Detailed Skill Performance")
                    .font(.title2)
                    .fontWeight(.bold)
                Spacer()
                StatusLegendButton {
                    SkillMasteryLegendView()
                }
            }
            
            if !profile.skillBreakdown.stuntBreakdown.isEmpty {
                SkillCategorySection(title: "Stunts", skills: profile.skillBreakdown.stuntBreakdown, color: AppConfiguration.Colors.accent)
            }
            
            if !profile.skillBreakdown.tumblingBreakdown.isEmpty {
                SkillCategorySection(title: "Tumbling", skills: profile.skillBreakdown.tumblingBreakdown, color: AppConfiguration.Colors.warning)
            }
            
            if !profile.skillBreakdown.jumpBreakdown.isEmpty {
                SkillCategorySection(title: "Jumps", skills: profile.skillBreakdown.jumpBreakdown, color: AppConfiguration.Colors.info)
            }
            
            if !profile.skillBreakdown.pyramidBreakdown.isEmpty {
                SkillCategorySection(title: "Pyramid", skills: profile.skillBreakdown.pyramidBreakdown, color: AppConfiguration.Colors.accent)
            }
        }
        .padding(AppConfiguration.UI.cardPadding)
        .background(
            RoundedRectangle(cornerRadius: AppConfiguration.UI.largeCornerRadius)
                .fill(AppConfiguration.Colors.cardBackground)
                .shadow(color: AppConfiguration.UI.Shadow.color, radius: AppConfiguration.UI.Shadow.largeRadius, x: AppConfiguration.UI.Shadow.largeX, y: AppConfiguration.UI.Shadow.largeY)
        )
    }
}

private struct SkillCategorySection: View {
    let title: String
    let skills: [SkillPerformanceDetail]
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(title)
                    .font(.headline)
                    .foregroundColor(color)
                
                Spacer()
                
                Text("\(skills.count) skills")
                    .font(.caption)
                    .foregroundColor(AppConfiguration.Colors.secondaryText)
            }
            
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 1), spacing: 8) {
                ForEach(skills.prefix(5)) { skill in
                    SkillDetailRow(skill: skill)
                }
            }
        }
        .padding(AppConfiguration.UI.mediumPadding)
        .background(
            RoundedRectangle(cornerRadius: AppConfiguration.UI.mediumCornerRadius)
                .fill(color.opacity(0.05))
        )
    }
}

private struct SkillDetailRow: View {
    let skill: SkillPerformanceDetail

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(skill.skillName)
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                Text(skill.difficulty)
                    .font(.caption)
                    .foregroundColor(AppConfiguration.Colors.secondaryText)
            }
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 2) {
                Text("\(Int(skill.hitRate * 100))%")
                    .font(.subheadline)
                    .fontWeight(.bold)
                    .foregroundColor(skill.status.color)
                
                Text("\(skill.hits)/\(skill.attempts)")
                    .font(.caption)
                    .foregroundColor(AppConfiguration.Colors.secondaryText)
            }
            
            Circle()
                .fill(skill.status.color)
                .frame(width: 8, height: 8)
        }
        .padding(.horizontal, AppConfiguration.UI.mediumPadding)
        .padding(.vertical, AppConfiguration.UI.smallPadding)
        .background(
            RoundedRectangle(cornerRadius: AppConfiguration.UI.smallCornerRadius)
                .fill(AppConfiguration.Colors.tertiaryBackground)
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(skill.skillName), \(skill.difficulty). Hit rate: \(Int(skill.hitRate * 100)) percent. \(skill.hits) out of \(skill.attempts) attempts.")
    }
}
