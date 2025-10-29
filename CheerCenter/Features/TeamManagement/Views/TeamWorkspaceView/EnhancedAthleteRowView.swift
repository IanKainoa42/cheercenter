import CoreData
import Foundation
import SwiftUI

struct EnhancedAthleteRowView: View {
    let athlete: Athlete
    @ObservedObject var athleteViewModel: AthleteViewModel
    var onEdit: ((Athlete) -> Void)?
    @State private var isExpanded = false
    @State private var showingAddSkill = false
    
    private var athleteName: String {
        AthleteNameFormatter.shortName(for: athlete)
    }
    
    private var skillStats: AthleteSkillStats {
        athleteViewModel.skillAssignmentService.getSkillAssignmentStats(for: athlete)
    }
    
    private var skillAssignments: [SkillAssignment] {
        athleteViewModel.skillAssignmentService.getSkillAssignments(for: athlete)
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Main athlete info row
            HStack(spacing: 12) {
                Image(systemName: "person.circle.fill")
                    .font(.title2)
                    .foregroundColor(.blue)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(athleteName)
                        .font(.body.weight(.medium))
                        .foregroundColor(.primary)
                    
                    if skillStats.hasSkills {
                        HStack(spacing: 12) {
                            Label("\(skillStats.totalSkills) skills", systemImage: "star.fill")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            
                            Label("\(skillStats.sectionCount) sections", systemImage: "list.bullet")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            
                            if skillStats.sequenceSkills > 0 {
                                Label("\(skillStats.sequenceSkills) sequences", systemImage: "arrow.triangle.2.circlepath")
                                    .font(.caption)
                                    .foregroundColor(.orange)
                            }
                        }
                    } else {
                        Text("No skills assigned")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                
                Spacer()
                
                // Edit button
                if let onEdit = onEdit {
                    Button(action: {
                        onEdit(athlete)
                    }) {
                        Image(systemName: "pencil.circle.fill")
                            .font(.title3)
                            .foregroundColor(.blue)
                    }
                    .buttonStyle(PlainButtonStyle())
                }
                
                // Add Skill button
                Button(action: {
                    showingAddSkill = true
                }) {
                    Image(systemName: "plus.circle.fill")
                        .font(.title3)
                        .foregroundColor(.green)
                }
                .buttonStyle(PlainButtonStyle())
                
                if skillStats.hasSkills {
                    Button(action: {
                        withAnimation(.easeInOut(duration: 0.3)) {
                            isExpanded.toggle()
                        }
                    }) {
                        Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }
            .padding(.vertical, 4)
            
            // Expanded skill details
            if isExpanded && skillStats.hasSkills {
                SkillDetailsSection(
                    groupedSkills: groupedSkills
                )
            }
        }
        .contentShape(Rectangle())
        .onTapGesture {
            if skillStats.hasSkills {
                withAnimation(.easeInOut(duration: 0.3)) {
                    isExpanded.toggle()
                }
            }
        }
        .sheet(isPresented: $showingAddSkill) {
            AthleteSkillSelectionView(athlete: athlete)
                .environmentObject(athleteViewModel)
        }
    }
    
    private var groupedSkills: [EnhancedAthleteSkillSection] {
        let grouped = Dictionary(grouping: skillAssignments) { $0.sectionName }
        return grouped.map { sectionName, skills in
            EnhancedAthleteSkillSection(sectionName: sectionName, skills: skills.sorted { $0.sectionOrder < $1.sectionOrder })
        }.sorted { $0.sectionName < $1.sectionName }
    }
}

// MARK: - Skill Details Section

private struct SkillDetailsSection: View {
    let groupedSkills: [EnhancedAthleteSkillSection]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Divider()
            
            ForEach(groupedSkills, id: \.sectionName) { section in
                VStack(alignment: .leading, spacing: 4) {
                    Text(section.sectionName)
                        .font(.caption.weight(.semibold))
                        .foregroundColor(.blue)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(Color.blue.opacity(0.1))
                        .cornerRadius(4)
                    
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
                        .padding(.leading, 12)
                    }
                }
            }
        }
        .padding(.top, 4)
    }
    
    private func difficultyColor(for difficulty: String) -> Color {
        AppConfiguration.Difficulty.color(for: difficulty)
    }
}

// MARK: - Supporting Models

private struct EnhancedAthleteSkillSection {
    let sectionName: String
    let skills: [SkillAssignment]
}

// MARK: - Preview

#Preview {
    EnhancedAthleteRowViewPreview()
}

private struct EnhancedAthleteRowViewPreview: View {
    var body: some View {
        let context = PersistenceController.preview.container.viewContext
        let athlete = Athlete(context: context)
        athlete.id = UUID()
        athlete.name = "John Doe"
        
        let coreDataService = BaseCoreDataService(context: context)
        let athleteViewModel = AthleteViewModel(coreDataService: coreDataService)
        
        return EnhancedAthleteRowView(
            athlete: athlete,
            athleteViewModel: athleteViewModel
        )
        .environment(\.managedObjectContext, context)
    }
}
