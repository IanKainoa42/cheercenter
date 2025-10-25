import CoreData
import SwiftUI

struct AthleteSelector: View {
    @Binding var selectedAthlete: NSManagedObject?
    let athletes: [NSManagedObject]
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Athlete:")
                .font(.subheadline)
                .fontWeight(.medium)
            
            Picker("Athlete", selection: $selectedAthlete
                        ) {
                            Text("Choose athlete...").tag(nil as NSManagedObject?)
                            ForEach(athletes, id: \.objectID) { athlete in
                                Text(athlete.value(forKey: "name") as? String ?? "Unknown Athlete").tag(athlete)
                            }
                        }
                        .pickerStyle(MenuPickerStyle())
        }
    }
}