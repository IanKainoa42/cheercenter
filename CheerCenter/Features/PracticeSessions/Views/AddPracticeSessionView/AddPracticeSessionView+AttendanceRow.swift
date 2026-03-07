import SwiftUI

/// A view that displays an athlete's attendance status with a segmented control
struct AddPracticeSessionViewAttendanceRow: View {
    let athlete: Athlete
    let status: AttendanceStatus
    let onStatusChange: (AttendanceStatus) -> Void

    var body: some View {
        VStack(spacing: 8) {
            Text(AthleteNameFormatter.shortName(for: athlete))
                .font(.subheadline)
                .fontWeight(.medium)
                .multilineTextAlignment(.center)
                .accessibilityLabel(AthleteNameFormatter.shortName(for: athlete))

            Picker("Status", selection: Binding(
                get: { status },
                set: { newValue in onStatusChange(newValue) }
            )) {
                ForEach(AttendanceStatus.allCases) { option in
                    Text(option.rawValue)
                        .tag(option)
                }
            }
            .pickerStyle(.segmented)
            .tint(status.tint)
        }
        .padding(AppConfiguration.UI.mediumPadding)
        .background(
            RoundedRectangle(cornerRadius: AppConfiguration.UI.mediumCornerRadius)
                .fill(Color(UIColor.tertiarySystemBackground))
        )
    }
}

#Preview("Attendance Row") {
    let context = PersistenceController.preview.container.viewContext
    let athlete = Athlete(context: context)
    athlete.name = "Alex Morgan"
    return AddPracticeSessionViewAttendanceRow(athlete: athlete, status: .present) { _ in }
        .environment(\.managedObjectContext, context)
        .padding()
}
