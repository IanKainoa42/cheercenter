import SwiftUI

struct AddPracticeSessionViewSessionDetails: View {
    @Binding var sessionDate: Date

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Run-thru Details")
                .font(.title2)
                .fontWeight(.semibold)
            
            VStack(spacing: 16) {
                DatePicker("Date", selection: $sessionDate, displayedComponents: [.date])
                    .datePickerStyle(.compact)
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(UIColor.secondarySystemBackground))
        )
    }
}

#Preview("Session Details") {
    @State var date = Date()
    return AddPracticeSessionViewSessionDetails(sessionDate: $date)
        .padding()
}

