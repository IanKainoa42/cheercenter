import SwiftUI
import CoreData

struct AthleteSelector: View {
    @Binding var attendanceStatuses: [NSManagedObjectID: AttendanceStatus]
    @Binding var selectedSkill: Skill?
    @Binding var selectedAthlete: Athlete?

    private var athletes: [Athlete] {
        guard let selectedSkill else { return [] }
        guard CoreDataSafetyUtils.isValidObject(selectedSkill) else { return [] }

        var allAthletes: Set<Athlete> = []

        if let athletesSet = CoreDataSafetyUtils.safeAccessRelationship({ selectedSkill.athletes as? Set<Athlete> }),
           let unwrapped = athletesSet {
            allAthletes.formUnion(unwrapped)
        }
        if let stuntGroupsSet = CoreDataSafetyUtils.safeAccessRelationship({ selectedSkill.stuntGroups as? Set<StuntGroup> }),
           let groups = stuntGroupsSet {
            let stuntGroupAthletes = groups.flatMap { getStuntGroupMembers($0) }
            allAthletes.formUnion(stuntGroupAthletes)
        }

        return Array(allAthletes).filter { athlete in
            CoreDataSafetyUtils.isValidObject(athlete) &&
            (attendanceStatuses[athlete.objectID] ?? .present) == .present
        }.sorted { ($0.name ?? "") < ($1.name ?? "") }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Athlete who performed the skill:")
                .font(.subheadline)
                .fontWeight(.medium)
            
            Picker("Athlete", selection: $selectedAthlete) {
                Text("Choose athlete...").tag(nil as Athlete?)
                ForEach(athletes, id: \.objectID) { athlete in
                    Text(AthleteNameFormatter.displayName(for: athlete, among: athletes)).tag(athlete as Athlete?)
                }
            }
            .pickerStyle(.menu)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

func getStuntGroupMembers(_ stuntGroup: StuntGroup) -> [Athlete] {
    var members: [Athlete] = []
    if let flyer = stuntGroup.flyer { members.append(flyer) }
    if let spotter = stuntGroup.spotter { members.append(spotter) }
    if let mainBase = stuntGroup.mainBase { members.append(mainBase) }
    if let sideBase = stuntGroup.sideBase { members.append(sideBase) }
    if let frontSpot = stuntGroup.frontSpot { members.append(frontSpot) }
    return members
}

#Preview("Athlete Selector") {
    let context = PersistenceController.preview.container.viewContext
    let skill = Skill(context: context)
    skill.name = "Standing Tuck"
    @State var statuses: [NSManagedObjectID: AttendanceStatus] = [:]
    @State var selSkill: Skill? = skill
    @State var selAthlete: Athlete? = nil
    return AthleteSelector(attendanceStatuses: $statuses, selectedSkill: $selSkill, selectedAthlete: $selAthlete)
        .environment(\.managedObjectContext, context)
        .padding()
}

