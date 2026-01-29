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
        VStack(alignment: .leading, spacing: AppConfiguration.UI.mediumPadding) {
            Text("Detailed Skill Performance")
                .font(.title2)
                .fontWeight(.bold)
            
            if !profile.skillBreakdown.stuntBreakdown.isEmpty {
                SkillCategorySection(title: "Stunts", skills: profile.skillBreakdown.stuntBreakdown, color: .purple)
            }
            
            if !profile.skillBreakdown.tumblingBreakdown.isEmpty {
                SkillCategorySection(title: "Tumbling", skills: profile.skillBreakdown.tumblingBreakdown, color: .orange)
            }
            
            if !profile.skillBreakdown.jumpBreakdown.isEmpty {
                SkillCategorySection(title: "Jumps", skills: profile.skillBreakdown.jumpBreakdown, color: .cyan)
            }
            
            if !profile.skillBreakdown.pyramidBreakdown.isEmpty {
                SkillCategorySection(title: "Pyramid", skills: profile.skillBreakdown.pyramidBreakdown, color: .pink)
            }
        }
        .padding(AppConfiguration.UI.mediumPadding)
        .background(
            RoundedRectangle(cornerRadius: AppConfiguration.UI.cardCornerRadius)
                .fill(AppConfiguration.Colors.cardBackground)
                .shadow(color: .black.opacity(0.1), radius: 8, x: 0, y: 4)
        )
    }
}

private struct SkillCategorySection: View {
    let title: String
    let skills: [SkillPerformanceDetail]
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: AppConfiguration.UI.mediumPadding) {
            HStack {
                Text(title)
                    .font(.headline)
                    .foregroundColor(color)
                
                Spacer()
                
                Text("\(skills.count) skills")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 1), spacing: AppConfiguration.UI.smallPadding) {
                ForEach(skills.prefix(5)) { skill in
                    SkillDetailRow(skill: skill)
                }
            }
        }
        .padding(AppConfiguration.UI.mediumPadding)
        .background(
            RoundedRectangle(cornerRadius: AppConfiguration.UI.cardCornerRadius)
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
        .padding(.horizontal, AppConfiguration.UI.mediumPadding)
        .padding(.vertical, AppConfiguration.UI.smallPadding)
        .background(
            RoundedRectangle(cornerRadius: AppConfiguration.UI.smallCornerRadius)
                .fill(AppConfiguration.Colors.tertiaryBackground)
        )
    }
}
