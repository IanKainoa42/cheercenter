import SwiftUI
import CoreData

struct AddPracticeSessionViewAttendance: View {
    let athletes: [Athlete]
    @Binding var attendanceStatuses: [NSManagedObjectID: AttendanceStatus]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Attendance")
                .font(.title2)
                .fontWeight(.semibold)

            Text("Mark who is present for this run-thru")
                .font(.subheadline)
                .foregroundColor(.secondary)

            if athletes.isEmpty {
                Text("No athletes on this team yet.")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding()
            } else {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: 12) {
                    ForEach(athletes, id: \.objectID) { athlete in
                        AddPracticeSessionViewAttendanceRow(
                            athlete: athlete,
                            status: attendanceStatuses[athlete.objectID] ?? .present,
                            onStatusChange: { newStatus in
                                attendanceStatuses[athlete.objectID] = newStatus
                            }
                        )
                    }
                }
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(UIColor.secondarySystemBackground))
        )
    }
}

// Preview removed due to iOS version compatibility

