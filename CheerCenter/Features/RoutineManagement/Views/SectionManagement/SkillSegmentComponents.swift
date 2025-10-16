import SwiftUI
import CoreData

// MARK: - Skill Segment Components

struct SkillSegmentGrid: View {
    let skills: [Skill]
    let selectedSkillIDs: Set<NSManagedObjectID>
    let onSelectSkill: (Skill) -> Void

    private var columns: [GridItem] {
        [GridItem(.adaptive(minimum: 100, maximum: 180), spacing: 8)]
    }

    var body: some View {
        LazyVGrid(columns: columns, alignment: .leading, spacing: 8) {
            ForEach(skills, id: \.objectID) { skill in
                SkillSegment(
                    title: skill.name ?? "Untitled Skill",
                    subtitle: skill.difficulty,
                    isSelected: selectedSkillIDs.contains(skill.objectID)
                ) {
                    onSelectSkill(skill)
                }
            }
        }
    }
}

struct SkillSegment: View {
    let title: String
    let subtitle: String?
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(isSelected ? .white : .primary)
                    .lineLimit(2)
                if let subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.caption2)
                        .foregroundColor(isSelected ? .white.opacity(0.9) : .secondary)
                        .lineLimit(1)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(isSelected ? Color.accentColor : Color(.systemGray6))
            )
        }
        .buttonStyle(.plain)
    }
}
