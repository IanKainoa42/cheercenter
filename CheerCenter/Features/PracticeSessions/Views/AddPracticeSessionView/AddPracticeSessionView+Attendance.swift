import CoreData
import SwiftUI

struct AddPracticeSessionViewAttendance: View {
    let athletes: [NSManagedObject]
    @Binding var attendanceStatuses: [NSManagedObjectID: AttendanceStatus]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Attendance")
                .font(.subheadline)
                .fontWeight(.medium)
            ForEach(athletes, id: \.objectID) { athlete in
                HStack {
                    Text(athlete.value(forKey: "name") as? String ?? "Unknown")
                    Spacer()
                    Picker("Status", selection: Binding(
                        get: { attendanceStatuses[athlete.objectID] ?? .present },
                        set: { attendanceStatuses[athlete.objectID] = $0 }
                    )) {
                        ForEach(AttendanceStatus.allCases) { status in
                            Text(status.rawValue).tag(status)
                        }
                    }
                    .pickerStyle(MenuPickerStyle())
                }
            }
        }
    }
}
