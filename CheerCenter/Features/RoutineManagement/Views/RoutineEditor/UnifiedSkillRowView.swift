import SwiftUI
import CoreData

/// Individual skill row view with assignment status and selection handling
struct UnifiedSkillRowView: View {
    let skill: Skill
    let isSelected: Bool
    let isMultiSelectMode: Bool
    let onTap: () -> Void
    let onToggleSelection: () -> Void
    
    @EnvironmentObject var skillViewModel: SkillViewModel
    
    private var isAssigned: Bool {
        // Check if this is a stunt/toss skill (uses stunt group assignment)
        if skillViewModel.isStuntSkill(skill.name ?? "") || skillViewModel.isTossSkill(skill.name ?? "") {
            return !(skill.stuntGroups?.allObjects.isEmpty ?? true)
        } else {
            // For individual skills (tumbling, jumps), check athlete assignments
            return !(skill.athletes?.allObjects.isEmpty ?? true)
        }
    }
    
    private var skillInstanceCount: Int {
        // Check if this is a stunt/toss skill (uses stunt group assignment)
        if skillViewModel.isStuntSkill(skill.name ?? "") || skillViewModel.isTossSkill(skill.name ?? "") {
            // For stunt groups: 1 stunt group = 1 skill instance (regardless of group size)
            if let stuntGroups = skill.stuntGroups as? Set<StuntGroup> {
                return stuntGroups.count
            }
            return 0
        } else {
            // For individual skills (tumbling, jumps): 1 athlete = 1 skill instance
            return skill.athletes?.count ?? 0
        }
    }
    
    var body: some View {
        HStack(spacing: 12) {
            // Selection indicator for multi-select mode
            if isMultiSelectMode {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundColor(isSelected ? .accentColor : .gray)
                    .onTapGesture {
                        onToggleSelection()
                    }
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(skill.name ?? "Unnamed Skill")
                    .font(.headline)
                    .foregroundColor(.primary)
                
                HStack(spacing: 8) {
                    // Level appropriateness
                    Text(skill.difficulty ?? "Unknown")
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundColor(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(difficultyColor(skill.difficulty ?? ""))
                        .cornerRadius(6)
                    
                    // Quantity/attempt count
                    Text(assignmentText)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .onAppear {
                            print("🔍 UnifiedSkillRowView displaying: \(skill.name ?? "Unknown") - assignmentText: \(assignmentText)")
                        }
                }
            }
            
            Spacer()
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 4)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(isSelected ? Color.accentColor.opacity(0.1) : Color.clear)
        )
        .contentShape(Rectangle())
        .onTapGesture {
            // Prevent multiple simultaneous taps
            DispatchQueue.main.async {
                if isMultiSelectMode {
                    onToggleSelection()
                } else {
                    onTap()
                }
            }
        }
    }
    
    private var assignmentText: String {
        // Check if this is a stunt/toss skill (uses stunt group assignment)
        if skillViewModel.isStuntSkill(skill.name ?? "") || skillViewModel.isTossSkill(skill.name ?? "") {
            if let stuntGroups = skill.stuntGroups as? Set<StuntGroup>, !stuntGroups.isEmpty {
                let groupNames = stuntGroups.compactMap { $0.name }.joined(separator: ", ")
                let totalMembers = stuntGroups.reduce(0) { total, group in
                    var memberCount = 0
                    if group.flyer != nil { memberCount += 1 }
                    if group.spotter != nil { memberCount += 1 }
                    if group.mainBase != nil { memberCount += 1 }
                    if group.sideBase != nil { memberCount += 1 }
                    if group.frontSpot != nil { memberCount += 1 }
                    return total + memberCount
                }
                if totalMembers == 0 {
                    return "\(groupNames) (no members)"
                } else if totalMembers == 1 {
                    return "\(groupNames) (1 member)"
                } else {
                    return "\(groupNames) (\(totalMembers) members)"
                }
            } else {
                return "No stunt groups assigned"
            }
        } else {
            // For individual skills (tumbling, jumps)
            if skillInstanceCount == 0 {
                return "Unassigned"
            } else if skillInstanceCount == 1 {
                return "1 athlete"
            } else {
                return "\(skillInstanceCount) athletes"
            }
        }
    }
    
    private func difficultyColor(_ difficulty: String) -> Color {
        switch difficulty {
        case "Level Appropriate":
            return .blue
        case "Advanced Level Appropriate":
            return .orange
        case "Elite Level Appropriate":
            return .red
        case "Beginner":
            return .green
        case "Intermediate":
            return .yellow
        case "Advanced":
            return .orange
        case "Elite":
            return .red
        default:
            return .gray
        }
    }
}
