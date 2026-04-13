import SwiftUI

/// Row view for displaying a sequence with its nested child skills
struct SequenceRowView: View {
    @ObservedObject var sequence: Skill
    let isSelected: Bool
    let isMultiSelectMode: Bool
    let onTap: () -> Void
    let onToggleSelection: () -> Void
    
    @EnvironmentObject var skillViewModel: SkillViewModel
    @State private var isExpanded = false
    
    private var childSkills: [Skill] {
        if let childSkillsSet = sequence.childSkills as? Set<Skill> {
            return Array(childSkillsSet).sorted { skill1, skill2 in
                if skill1.sectionOrder != skill2.sectionOrder {
                    return skill1.sectionOrder < skill2.sectionOrder
                }
                return (skill1.name ?? "") < (skill2.name ?? "")
            }
        }
        return []
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Sequence header row
            HStack(spacing: 12) {
                // Selection indicator for multi-select mode
                if isMultiSelectMode {
                    Button(action: {
                        onToggleSelection()
                    }) {
                        Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                            .font(.title3)
                            .foregroundColor(isSelected ? .accentColor : .gray)
                            .frame(minWidth: 44, minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(isSelected ? "Deselect \(sequence.name ?? "Sequence")" : "Select \(sequence.name ?? "Sequence")")
                }
                
                // Expand/collapse button
                Button(action: {
                    withAnimation {
                        isExpanded.toggle()
                    }
                }) {
                    Image(systemName: isExpanded ? "chevron.down" : "chevron.right")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .frame(width: 20)
                        .frame(minWidth: 44, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(isExpanded ? "Collapse \(sequence.name ?? "sequence")" : "Expand \(sequence.name ?? "sequence")")
                
                // Sequence icon
                Image(systemName: "square.stack.3d.up.fill")
                    .font(.caption)
                    .foregroundColor(AppConfiguration.Colors.primary)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(sequence.name ?? "Unnamed Sequence")
                        .font(.headline)
                        .foregroundColor(.primary)
                    
                    HStack(spacing: 8) {
                        Text("Sequence")
                            .font(.caption)
                            .fontWeight(.medium)
                            .foregroundColor(.white)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(AppConfiguration.Colors.primary)
                            .cornerRadius(AppConfiguration.UI.smallCornerRadius)
                        
                        Text("\(childSkills.count) skill\(childSkills.count == 1 ? "" : "s")")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                
                Spacer()
            }
            .padding(.vertical, 8)
            .padding(.horizontal, 4)
            .background(
                RoundedRectangle(cornerRadius: AppConfiguration.UI.smallCornerRadius)
                    .fill(isSelected ? Color.accentColor.opacity(0.1) : Color.clear)
            )
            .contentShape(Rectangle())
            .onTapGesture {
                onTap()
            }
            .accessibilityHint(isMultiSelectMode ? "Toggles selection" : "Views sequence details")
            .accessibilityAddTraits(isSelected && isMultiSelectMode ? [.isButton, .isSelected] : [.isButton])

            // Child skills (nested)
            if isExpanded && !childSkills.isEmpty {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(childSkills, id: \.objectID) { childSkill in
                        HStack(spacing: 12) {
                            // Indent for nested children
                            Spacer()
                                .frame(width: 44) // Match parent indentation
                            
                            Image(systemName: "arrow.turn.down.right")
                                .font(.caption2)
                                .foregroundColor(.secondary.opacity(0.5))
                            
                            VStack(alignment: .leading, spacing: 4) {
                                Text(childSkill.name ?? "Unnamed Skill")
                                    .font(.subheadline)
                                    .foregroundColor(.primary)
                                
                                HStack(spacing: 8) {
                                    DifficultyBadge(difficulty: childSkill.difficulty ?? "Unknown")
                                }
                            }
                            
                            Spacer()
                        }
                        .padding(.vertical, 6)
                        .padding(.horizontal, 4)
                        .background(
                            RoundedRectangle(cornerRadius: AppConfiguration.UI.smallCornerRadius)
                                .fill(Color.secondary.opacity(0.05))
                        )
                    }
                }
                .padding(.leading, 12)
                .padding(.top, 4)
            }
        }
    }
}
