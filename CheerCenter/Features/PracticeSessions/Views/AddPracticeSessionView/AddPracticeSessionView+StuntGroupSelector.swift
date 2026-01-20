import CoreData
import SwiftUI

struct StuntGroupSelector: View {
    @Binding var attendanceStatuses: [UUID: AttendanceStatus]
    @Binding var selectedSkill: Skill?
    @Binding var selectedStuntGroup: StuntGroup?

    private var stuntGroups: [StuntGroup] {
        guard let selectedSkill else { return [] }
        guard let groups = selectedSkill.stuntGroups as? Set<StuntGroup> else { return [] }

        return
            groups
            .filter { isGroupAvailable($0) }
            .sorted { ($0.name ?? "") < ($1.name ?? "") }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Stunt group:")
                .font(.subheadline)
                .fontWeight(.medium)

            Picker("Stunt Group", selection: $selectedStuntGroup) {
                Label("None", systemImage: "xmark.circle")
                    .tag(nil as StuntGroup?)

                ForEach(stuntGroups, id: \.objectID) { group in
                    Text(group.name ?? "Group").tag(group as StuntGroup?)
                }
            }
            .pickerStyle(MenuPickerStyle())
            .frame(maxWidth: CGFloat.infinity, alignment: Alignment.leading)
        }
    }

    private func isGroupAvailable(_ group: StuntGroup) -> Bool {
        let members = getStuntGroupMembers(group)
        // A group is available only if all members are present
        return members.allSatisfy { athlete in
            guard let athleteID = athlete.id else { return false }
            return attendanceStatuses[athleteID] == AttendanceStatus.present
        }
    }
}

// Preview removed due to iOS version compatibility
