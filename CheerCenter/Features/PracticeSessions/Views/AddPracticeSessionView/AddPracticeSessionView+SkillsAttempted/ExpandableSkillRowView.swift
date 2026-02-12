import SwiftUI

struct ExpandableSkillRowView: View {
    let skill: Skill
    let isSelected: Bool
    let isExpanded: Bool
    @Binding var expandedStuntGroups: Set<StuntGroup>
    @Binding var attemptedStuntGroups: Set<StuntGroup>
    let attendanceStatuses: [Athlete: AttendanceStatus]
    let onToggleSelection: () -> Void
    let onToggleExpansion: () -> Void

    var body: some View {
        UnifiedSelectableSkillRow(
            skill: skill,
            isSelected: isSelected,
            isExcluded: false,
            isExpanded: isExpanded,
            expandedStuntGroups: $expandedStuntGroups,
            attemptedStuntGroups: $attemptedStuntGroups,
            onToggleSelection: onToggleSelection,
            onToggleExpansion: onToggleExpansion
        )
    }
}
