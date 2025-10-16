import SwiftUI
import CoreData

// MARK: - Numbered Section Row View

struct NumberedSectionRowView: View {
    let sectionNumber: Int16
    let skills: [Skill]
    let selectedSkillIDs: Set<NSManagedObjectID>
    let onSelectSkill: (Skill) -> Void
    let onManage: () -> Void
    let onDelete: () -> Void
    
    private var assignedSkillsCount: Int {
        skills.filter { !($0.athletes?.allObjects.isEmpty ?? true) }.count
    }
    
    private var totalAthletes: Int {
        skills.compactMap { $0.athletes?.count }.reduce(0, +)
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Section \(sectionNumber)")
                        .font(.headline)
                        .foregroundColor(.primary)
                    
                    HStack(spacing: 12) {
                        Label("\(skills.count) skills", systemImage: "star.fill")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        
                        Label("\(assignedSkillsCount) assigned", systemImage: "person.fill")
                            .font(.caption)
                            .foregroundColor(assignedSkillsCount == skills.count && !skills.isEmpty ? .green : .orange)
                        
                        if totalAthletes > 0 {
                            Label("\(totalAthletes) athletes", systemImage: "person.2.fill")
                                .font(.caption)
                                .foregroundColor(.blue)
                        }
                    }
                }
                
                Spacer()
                
                HStack(spacing: 8) {
                    Button("Manage") {
                        onManage()
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    
                    Button("Delete", role: .destructive) {
                        onDelete()
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
            }
            
            if !skills.isEmpty {
                SkillSegmentGrid(
                    skills: skills,
                    selectedSkillIDs: selectedSkillIDs,
                    onSelectSkill: onSelectSkill
                )
            }
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 16)
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.1), radius: 2, x: 0, y: 1)
    }
}
