import CoreData
import SwiftUI

struct AthleteSelector: View {
    @Binding var selectedAthlete: Athlete?
    let athletes: [Athlete]
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Athlete:")
                .font(.subheadline)
                .fontWeight(.medium)

            Picker(
                "Athlete", selection: $selectedAthlete
            ) {
                Label("None", systemImage: "xmark.circle")
                    .tag(nil as Athlete?)

                ForEach(athletes, id: \.objectID) { athlete in
                    Text(AthleteNameFormatter.fullName(for: athlete))
                        .tag(athlete as Athlete?)
                }
            }
            .pickerStyle(MenuPickerStyle())
        }
    }
}
