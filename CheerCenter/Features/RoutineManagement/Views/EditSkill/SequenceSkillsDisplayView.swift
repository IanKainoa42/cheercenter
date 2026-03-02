import SwiftUI

// MARK: - Sequence Skills Display View

struct SequenceSkillsDisplayView: View {
    let skill: Skill
    let skillViewModel: SkillViewModel
    
    var body: some View {
        VStack(spacing: 4) {
            Text("Sequence Skills:")
                .font(.caption)
                .fontWeight(.semibold)
            
            let skillCounts = skillViewModel.getSequenceSkillCounts(for: skill)
            ForEach(Array(skillCounts.keys.sorted()), id: \.self) { skillName in
                HStack {
                    Text(skillName)
                        .font(.caption)
                    Spacer()
                    Text("\(skillCounts[skillName] ?? 0)")
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundColor(AppConfiguration.Colors.primary)
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(AppConfiguration.Colors.primary.opacity(0.1))
        .cornerRadius(AppConfiguration.UI.smallCornerRadius)
    }
}
