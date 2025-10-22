import SwiftUI

struct AddPracticeSessionViewSessionDetails: View {
    @Binding var sessionDate: Date
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Session Date")
                .font(.subheadline)
                .fontWeight(.medium)
            DatePicker("Date", selection: $sessionDate, displayedComponents: .date)
                .datePickerStyle(CompactDatePickerStyle())
        }
    }
}
