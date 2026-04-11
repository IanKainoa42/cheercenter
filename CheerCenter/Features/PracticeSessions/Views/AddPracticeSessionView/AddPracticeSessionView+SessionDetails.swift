import SwiftUI

struct AddPracticeSessionViewSessionDetails: View {
    @Binding var sessionDate: Date
    var focus: Binding<String>?
    var notes: Binding<String>?
    
    var body: some View {
        VStack(alignment: .leading, spacing: AppConfiguration.UI.largePadding) {
            VStack(alignment: .leading, spacing: AppConfiguration.UI.smallPadding) {
                FormFieldLabel("Session Date")
                DatePicker("Date", selection: $sessionDate, displayedComponents: .date)
                    .datePickerStyle(CompactDatePickerStyle())
            }

            if let focusBinding = focus {
                VStack(alignment: .leading, spacing: AppConfiguration.UI.smallPadding) {
                    FormFieldLabel("Focus")
                    TextField("e.g. Clean stunts, Energy", text: focusBinding)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                        .accessibilityLabel("Session Focus")
                }
            }

            if let notesBinding = notes {
                VStack(alignment: .leading, spacing: AppConfiguration.UI.smallPadding) {
                    FormFieldLabel("Notes")
                    TextField("Optional session notes", text: notesBinding, axis: .vertical)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                        .lineLimit(3...6)
                        .accessibilityLabel("Session Notes")
                }
            }
        }
    }
}
