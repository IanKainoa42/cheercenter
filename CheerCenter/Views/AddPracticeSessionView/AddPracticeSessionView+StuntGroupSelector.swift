import SwiftUI
import CoreData

struct StuntGroupSelector: View {
    @Binding var attendanceStatuses: [NSManagedObjectID: AttendanceStatus]
    @Binding var selectedSkill: Skill?
    @Binding var selectedStuntGroup: StuntGroup?

    private var stuntGroups: [StuntGroup] {
        guard let selectedSkill else { return [] }
        guard let groups = selectedSkill.stuntGroups as? Set<StuntGroup> else { return [] }

        return groups
            .filter { isGroupAvailable($0) }
            .sorted { ($0.name ?? "") < ($1.name ?? "") }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Stunt group:")
                .font(.subheadline)
                .fontWeight(.medium)

            Picker("Stunt Group", selection: $selectedStuntGroup) {
                Text("Choose group...").tag(nil as StuntGroup?)
                ForEach(stuntGroups, id: \.objectID) { group in
                    Text(group.name ?? "Group").tag(group as StuntGroup?)
                }
            }
            .pickerStyle(.menu)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func isGroupAvailable(_ group: StuntGroup) -> Bool {
        let members = getStuntGroupMembers(group)
        // A group is available only if all members are present
        return members.allSatisfy { athlete in
            attendanceStatuses[athlete.objectID] == .present
        }
    }
}

#Preview("Group Selector") {
    let context = PersistenceController.preview.container.viewContext
    let group = StuntGroup(context: context)
    group.name = "Main Stunt"
    @State var statuses: [NSManagedObjectID: AttendanceStatus] = [:]
    @State var selSkill: Skill? = nil
    @State var selGroup: StuntGroup? = nil
    return StuntGroupSelector(attendanceStatuses: $statuses, selectedSkill: $selSkill, selectedStuntGroup: $selGroup)
        .environment(\.managedObjectContext, context)
        .padding()
}

