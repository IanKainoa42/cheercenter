import SwiftUI
import CoreData

struct SkillRowView: View {
    let skill: OfficialSkill
    let onTap: () -> Void
    let isSelected: Bool
    let isInRoutine: Bool
    
    init(skill: OfficialSkill, onTap: @escaping () -> Void, isSelected: Bool = false, isInRoutine: Bool = false) {
        self.skill = skill
        self.onTap = onTap
        self.isSelected = isSelected
        self.isInRoutine = isInRoutine
    }
    
    var body: some View {
        Button(action: onTap) {
            HStack(alignment: .top, spacing: 12) {
                // Selection indicator
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundColor(isSelected ? .blue : .gray)
                    .imageScale(.large)
                    .frame(width: 24, height: 24)
                
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        HStack(spacing: 8) {
                            Text(skill.name)
                                .font(.headline)
                                .foregroundColor(isSelected ? .blue : .primary)
                                .multilineTextAlignment(.leading)
                            
                            if isInRoutine {
                                Text("IN ROUTINE")
                                    .font(.caption2)
                                    .fontWeight(.bold)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Color.green)
                                    .foregroundColor(.white)
                                    .cornerRadius(4)
                            }
                        }
                        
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
                            .foregroundColor(.orange)
                            .italic()
                    }
                    
                    Text(skill.category)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
            }
            .padding(.vertical, 8)
            .padding(.horizontal, 12)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(isSelected ? Color.blue.opacity(0.1) : Color.clear)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(isSelected ? Color.blue : Color.gray.opacity(0.3), lineWidth: isSelected ? 2 : 1)
                    )
            )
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
