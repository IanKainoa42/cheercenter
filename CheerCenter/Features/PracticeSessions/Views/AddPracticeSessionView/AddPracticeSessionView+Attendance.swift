import CoreData
import Foundation
import SwiftUI

struct AddPracticeSessionViewAttendance: View {
    let athletes: [NSManagedObject]
    @Binding var attendanceStatuses: [NSManagedObjectID: AttendanceStatus]
    @Binding var excludedSkills: [NSManagedObjectID: Set<NSManagedObjectID>]
    let allSkills: [Skill]

    @State private var selectedAthleteForParticipation: Athlete?

    init(
        athletes: [NSManagedObject],
        attendanceStatuses: Binding<[NSManagedObjectID: AttendanceStatus]>,
        excludedSkills: Binding<[NSManagedObjectID: Set<NSManagedObjectID>]>, allSkills: [Skill]
    ) {
        self.athletes = athletes
        self._attendanceStatuses = attendanceStatuses
        self._excludedSkills = excludedSkills
        self.allSkills = allSkills
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Attendance")
                .font(.subheadline)
                .fontWeight(.medium)
            ForEach(athletes, id: \.objectID) { (athlete: NSManagedObject) in
                AttendanceRowView(
                    athlete: athlete,
                    status: Binding(
                        get: { attendanceStatuses[athlete.objectID] ?? .present },
                        set: { attendanceStatuses[athlete.objectID] = $0 }
                    ),
                    onSettingsTapped: {
                        if let athlete = athlete as? Athlete {
                            selectedAthleteForParticipation = athlete
                        }
                    }
                )
            }
        }
        .sheet(item: $selectedAthleteForParticipation) { athlete in
            AthleteParticipationView(
                athlete: athlete,
                allSkills: allSkills,
                excludedSkills: $excludedSkills
            )
        }
    }
}

struct AttendanceRowView: View {
    let athlete: NSManagedObject
    @Binding var status: AttendanceStatus
    let onSettingsTapped: () -> Void

    var body: some View {
        HStack {
            Text(athlete.value(forKey: "name") as? String ?? "Unknown")
            Spacer()
            Picker("Status", selection: $status) {
                ForEach(AttendanceStatus.allCases) { status in
                    Text(status.rawValue).tag(status)
                }
            }
            .pickerStyle(MenuPickerStyle())

            if status == .present {
                Button(action: onSettingsTapped) {
                    Image(systemName: "gear")
                        .foregroundColor(.blue)
                }
            }
        }
    }
}
