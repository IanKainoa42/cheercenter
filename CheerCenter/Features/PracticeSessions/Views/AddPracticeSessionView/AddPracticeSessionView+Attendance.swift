import CoreData
import Foundation
import SwiftUI

struct AddPracticeSessionViewAttendance: View {
    let athletes: [Athlete]
    @Binding var attendanceStatuses: [Athlete: AttendanceStatus]
    @Binding var excludedSkills: [Athlete: Set<Skill>]
    let allSkills: [Skill]

    @State private var selectedAthleteForParticipation: Athlete?

    init(
        athletes: [Athlete],
        attendanceStatuses: Binding<[Athlete: AttendanceStatus]>,
        excludedSkills: Binding<[Athlete: Set<Skill>]>, allSkills: [Skill]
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
            ForEach(athletes, id: \.objectID) { (athlete: Athlete) in
                AttendanceRowView(
                    athlete: athlete,
                    status: Binding(
                        get: { attendanceStatuses[athlete] ?? .present },
                        set: { attendanceStatuses[athlete] = $0 }
                    )
                ) {
                        selectedAthleteForParticipation = athlete
                }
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
    let athlete: Athlete
    @Binding var status: AttendanceStatus
    let onSettingsTapped: () -> Void

    var body: some View {
        HStack {
            Text(athlete.name ?? "Unknown")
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
                        .foregroundColor(AppConfiguration.Colors.primary)
                }
                .accessibilityLabel("Edit attendance settings")
            }
        }
    }
}
