import SwiftUI

struct EnhancedSectionHeaderView: View {
    let sectionNumber: Int16
    let skills: [Skill]
    let skillViewModel: SkillViewModel
    let onAddSkill: () -> Void
    
    private var assignedSkillsCount: Int {
        skills.filter { !($0.athletes?.allObjects.isEmpty ?? true) }.count
    }
    
    private var skillInstancesCount: Int {
        skillViewModel.getTotalSkillInstances(for: skills)
    }
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Section \(sectionNumber)")
                    .font(.headline)
                    .fontWeight(.semibold)
                    .foregroundColor(.primary)
                
                Text("\(assignedSkillsCount)/\(skills.count) assigned • \(skillInstancesCount) attempts")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            // Add Skill button
            Button(action: onAddSkill) {
                HStack(spacing: 4) {
                    Image(systemName: "plus.circle.fill")
                        .font(.caption)
                    Text("Add Skill")
                        .font(.caption)
                        .fontWeight(.medium)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color.blue.opacity(0.1))
                .foregroundColor(.blue)
                .cornerRadius(6)
            }
            .buttonStyle(.plain)
            
            // Section completion indicator
            HStack(spacing: 8) {
                if assignedSkillsCount == skills.count && skills.count > 0 {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                        .font(.caption)
                } else if skills.count > 0 {
                    // Show assignment progress
                    Text("\(assignedSkillsCount)/\(skills.count)")
                        .font(.caption2)
                        .fontWeight(.medium)
                        .foregroundColor(.orange)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.orange.opacity(0.1))
                        .cornerRadius(4)
                }
            }
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 4)
    }
}
