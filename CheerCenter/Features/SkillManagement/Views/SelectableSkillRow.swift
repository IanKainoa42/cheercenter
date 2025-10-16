import SwiftUI

struct SelectableSkillRow: View {
    let skill: OfficialSkill
    let isSelected: Bool
    let onToggle: () -> Void

    var body: some View {
        Button(action: onToggle) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundColor(isSelected ? .blue : .gray)
                    .imageScale(.large)
                    .frame(width: 24, height: 24)

                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(skill.name)
                            .font(.headline)
                            .foregroundColor(isSelected ? .blue : .primary)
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
