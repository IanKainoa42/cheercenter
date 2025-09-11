import SwiftUI
import CoreData

struct SkillRowView: View {
    let skill: OfficialSkill
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(skill.name)
                        .font(.headline)
                        .foregroundColor(.primary)
                        .multilineTextAlignment(.leading)
                    
                    Spacer()
                    
                    Text(skill.difficulty)
                        .font(.caption)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(difficultyColor)
                        .foregroundColor(.white)
                        .cornerRadius(8)
                }
                
                if skill.isSequence, let sequenceSkills = skill.sequenceSkills {
                    Text("Sequence: \(sequenceSkills)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Text(skill.category)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding(.vertical, 4)
        }
        .buttonStyle(PlainButtonStyle())
    }
    
    private var difficultyColor: Color {
        switch skill.difficulty {
        case "Level Appropriate":
            return .green
        case "Advanced Level Appropriate":
            return .orange
        case "Elite Level Appropriate":
            return .red
        default:
            return .gray
        }
    }
}
