import SwiftUI

struct CurrentSkillInfoView: View {
    let skill: Skill
    let currentTeamLevel: Int
    @EnvironmentObject var skillViewModel: SkillViewModel
    
    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Text(NSLocalizedString("Current Skill", comment: "Label for current skill section"))
                    .font(.headline)
                    .foregroundColor(.secondary)
                
                Spacer()
                
                Text(NSLocalizedString("Level \(currentTeamLevel) Team", comment: "Team level indicator"))
                    .font(.caption)
                    .foregroundColor(AppConfiguration.Colors.primary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(AppConfiguration.Colors.primary.opacity(0.1))
                    .cornerRadius(AppConfiguration.UI.smallCornerRadius)
            }
            
            HStack {
                Text(skill.name ?? NSLocalizedString("Unnamed Skill", comment: "Default name for skills without names"))
                    .font(.title2)
                    .fontWeight(.bold)
                
                if skill.isSequence {
                    Image(systemName: "arrow.triangle.2.circlepath")
                        .foregroundColor(AppConfiguration.Colors.primary)
                }
            }
            
            Text(skill.difficulty ?? NSLocalizedString("Unknown", comment: "Default difficulty for skills without difficulty"))
                .font(.subheadline)
                .foregroundColor(.secondary)
                .padding(.horizontal, 12)
                .padding(.vertical, 4)
                .background(Color.gray.opacity(0.15))
                .cornerRadius(AppConfiguration.UI.smallCornerRadius)
            
            if skill.isSequence,
               let sequenceSkills = skill.sequenceSkills,
               !sequenceSkills.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                SequenceSkillsDisplayView(skill: skill, skillViewModel: skillViewModel)
            }
        }
        .padding()
        .background(Color.gray.opacity(0.1))
        .cornerRadius(AppConfiguration.UI.mediumCornerRadius)
        .padding(.horizontal)
    }
}

#Preview {
    CurrentSkillInfoView(skill: Skill(), currentTeamLevel: 1)
        .environmentObject(SkillViewModel())
}
