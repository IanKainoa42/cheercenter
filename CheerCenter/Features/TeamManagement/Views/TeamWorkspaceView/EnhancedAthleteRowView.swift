import CoreData
import Foundation
import SwiftUI

struct EnhancedAthleteRowView: View {
    let athlete: Athlete
    let skillStats: AthleteSkillStats
    let groupedSkills: [EnhancedAthleteSkillSection]
    var onEdit: ((Athlete) -> Void)?

    @State private var isExpanded = false
    @State private var showingAddSkill = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            AthleteRowHeader(
                athlete: athlete,
                skillStats: skillStats,
                isExpanded: $isExpanded,
                onEdit: {
                    if let onEdit { onEdit(athlete) }
                },
                onAddSkill: { showingAddSkill = true }
            )
            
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
            // The parent view is now responsible for providing the correct sheet content.
            // This makes EnhancedAthleteRowView more reusable.
            AthleteSkillSelectionView(athlete: athlete) // ViewModel is injected by parent
        }
    }
}

// MARK: - Supporting Components

/// Header component for athlete row showing name, stats, and action buttons
struct AthleteRowHeader: View {
    let athlete: Athlete
    let skillStats: AthleteSkillStats
    @Binding var isExpanded: Bool
    let onEdit: () -> Void
    let onAddSkill: () -> Void
    
    var body: some View {
        HStack(spacing: 12) {
            // Athlete name
            VStack(alignment: .leading, spacing: 4) {
                Text(AthleteNameFormatter.shortName(for: athlete))
                    .font(.headline)
                    .foregroundColor(.primary)
                
                if skillStats.hasSkills {
                    Text("\(skillStats.totalSkills) skill\(skillStats.totalSkills == 1 ? "" : "s") in \(skillStats.sectionCount) section\(skillStats.sectionCount == 1 ? "" : "s")")
                        .font(.caption)
                        .foregroundColor(.secondary)
                } else {
                    Text("No skills assigned")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            Spacer()
            
            // Action buttons
            HStack(spacing: 8) {
                Button(action: onAddSkill) {
                    Image(systemName: "plus.circle.fill")
                        .foregroundColor(.blue)
                        .font(.title3)
                }
                
                Button(action: onEdit) {
                    Image(systemName: "pencil")
                        .foregroundColor(.blue)
                        .font(.body)
                }
                
                if skillStats.hasSkills {
                    Button(action: { isExpanded.toggle() }) {
                        Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                            .foregroundColor(.blue)
                            .font(.caption)
                    }
                }
            }
        }
        .padding(.vertical, 4)
    }
}

/// Section showing detailed skill information grouped by section
struct SkillDetailsSection: View {
    let groupedSkills: [EnhancedAthleteSkillSection]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(groupedSkills) { section in
                VStack(alignment: .leading, spacing: 6) {
                    Text(section.sectionName)
                        .font(.caption.weight(.semibold))
                        .foregroundColor(.blue)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.blue.opacity(0.1))
                        .cornerRadius(6)
                    
                    ForEach(section.skills, id: \.id) { skillAssignment in
                        HStack {
                            Text(skillAssignment.skillName)
                                .font(.subheadline)
                            
                            Spacer()
                            
                            if !skillAssignment.difficulty.isEmpty {
                                Text(skillAssignment.difficulty)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Color.gray.opacity(0.1))
                                    .cornerRadius(4)
                            }
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                    }
                }
                .padding(.top, 4)
            }
        }
        .padding(.top, 8)
        .padding(.leading, 8)
    }
}

// MARK: - Supporting Models

/// Model representing a section of skills for an athlete
struct EnhancedAthleteSkillSection: Identifiable {
    var id: String { sectionName }
    let sectionName: String
    let skills: [SkillAssignment]
}

// MARK: - Preview

#Preview {
    EnhancedAthleteRowViewPreview()
}

private struct EnhancedAthleteRowViewPreview: View {
    var body: some View {        
        // Use the test stack and mock factory for a rich, isolated preview
        let context = SharedTestCoreDataStack.shared.managedObjectContext
        let factory = MockDataFactory(context: context)

        // Create a team, routine, and an athlete with some skills
        let team = factory.createTeam(name: "Preview Team")
        let routine = factory.createRoutine(team: team)
        let athlete = factory.createAthlete(name: "John Doe", team: team)
        let skill1 = factory.createSkill(name: "Back Handspring", sectionName: "Tumbling", routine: routine)
        let skill2 = factory.createSkill(name: "Toe Touch", sectionName: "Jumps", routine: routine)
        athlete.addToSkills(skill1)
        athlete.addToSkills(skill2)
        factory.saveContext()

        // Initialize view models and services needed for the row
        let coreDataService = BaseCoreDataService(context: context)
        let athleteViewModel = AthleteViewModel(coreDataService: coreDataService)
        let skillStats = athleteViewModel.skillAssignmentService.getSkillAssignmentStats(for: athlete)
        let skillAssignments = athleteViewModel.skillAssignmentService.getSkillAssignments(for: athlete)
        let grouped = Dictionary(grouping: skillAssignments) { $0.sectionName }
        let groupedSkills = grouped.map { sectionName, skills in
            EnhancedAthleteSkillSection(sectionName: sectionName, skills: skills.sorted { $0.sectionOrder < $1.sectionOrder })
        }.sorted { $0.sectionName < $1.sectionName }

        return EnhancedAthleteRowView(athlete: athlete, skillStats: skillStats, groupedSkills: groupedSkills)
            .environment(\.managedObjectContext, context)
            .environmentObject(athleteViewModel)
    }
}
