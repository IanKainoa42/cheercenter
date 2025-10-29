import CoreData
import SwiftUI

// MARK: - Stunt Skill Card

struct StuntSkillCard: View {
    let skill: Skill

    @EnvironmentObject var skillViewModel: SkillViewModel
    @EnvironmentObject var stuntGroupViewModel: StuntGroupViewModel
    @State private var showingAssignmentSheet = false
    
    private var assignedGroups: [StuntGroup] {
        guard let groups = skill.stuntGroups as? Set<StuntGroup> else { return [] }
        return Array(groups).sorted { ($0.name ?? "") < ($1.name ?? "") }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            StuntSkillHeader(skill: skill, hasAssignments: !assignedGroups.isEmpty)
            
            StuntSkillAssignedGroups(assignedGroups: assignedGroups)
            
            // Actions
            HStack {
                Button(action: { showingAssignmentSheet = true }) {
                    Label(assignedGroups.isEmpty ? "Assign Group" : "Manage Groups", systemImage: "person.3.fill")
                        .font(.caption)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .accessibilityLabel(assignedGroups.isEmpty ? "Assign Group" : "Manage Groups")
                .accessibilityHint(assignedGroups.isEmpty ? "Assign stunt groups to this skill" : "Manage stunt group assignments for this skill")
                
                Spacer()
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(UIColor.systemBackground))
                .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)
        )
        .sheet(isPresented: $showingAssignmentSheet) {
            SkillAssignmentView(skill: skill, forceStuntGroupAssignment: true)
                .environmentObject(skillViewModel)
                .environmentObject(stuntGroupViewModel)
        }
    }
}

// MARK: - Stunt Skill Card Components

private struct StuntSkillHeader: View {
    let skill: Skill
    let hasAssignments: Bool
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(skill.name ?? "Unknown Skill")
                    .font(.headline)
                
                HStack {
                    Text(skill.difficulty ?? "Unknown")
                        .font(.caption)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(difficultyColor)
                        .foregroundColor(.white)
                        .cornerRadius(6)
                    
                    Text(skill.sectionName ?? "Unknown Section")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            Spacer()
            
            if !hasAssignments {
                Image(systemName: "exclamationmark.circle.fill")
                    .foregroundColor(.orange)
            }
        }
    }
    
    private var difficultyColor: Color {
        switch skill.difficulty {
        case "Level Appropriate":
            return .blue
        case "Advanced Level Appropriate":
            return .orange
        case "Elite Level Appropriate":
            return .red
        default:
            return .gray
        }
    }
}

private struct StuntSkillAssignedGroups: View {
    let assignedGroups: [StuntGroup]
    
    var body: some View {
        if !assignedGroups.isEmpty {
            Divider()
            
            VStack(alignment: .leading, spacing: 4) {
                Text("Assigned Groups")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                ForEach(assignedGroups, id: \.objectID) { group in
                    Text("• \(group.name ?? "Unknown")")
                        .font(.caption)
                }
            }
        } else {
            Text("No stunt groups assigned")
                .font(.caption)
                .foregroundColor(.orange)
        }
    }
}