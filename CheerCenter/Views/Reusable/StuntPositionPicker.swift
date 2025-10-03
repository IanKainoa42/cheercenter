import SwiftUI
import CoreData

// MARK: - Stunt Position Picker Component

struct StuntPositionPicker: View {
    let role: StuntRole
    let athletes: [Athlete]
    @Binding var selectedId: NSManagedObjectID?
    let onSelectionChange: (NSManagedObjectID?) -> Void
    let safeAthlete: (NSManagedObjectID?) -> Athlete?
    let isAthleteSelectedInOtherPosition: (NSManagedObjectID?, StuntRole) -> Bool
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Picker(NSLocalizedString(role.rawValue, comment: "Stunt position picker label"), selection: $selectedId) {
                // Explicit type annotation prevents future refactoring issues
                Text(NSLocalizedString("None", comment: "No selection option")).tag(nil as NSManagedObjectID?)
                ForEach(athletes, id: \.objectID) { athlete in
                    Text(AthleteNameFormatter.displayName(for: athlete, among: athletes))
                        .tag(athlete.objectID as NSManagedObjectID?)
                        .disabled(isAthleteSelectedInOtherPosition(athlete.objectID, role))
                }
            }
            .pickerStyle(.menu)
            .onChange(of: selectedId) { _, newId in
                onSelectionChange(newId)
            }
            
            // Show warning if athlete is already assigned to another stunt group
            PositionWarningView(
                athlete: safeAthlete(selectedId),
                role: role,
                groups: nil
            )
        }
    }
}

// MARK: - Preview

#Preview {
    let context = PersistenceController.shared.container.viewContext
    let athlete = Athlete(context: context)
    athlete.id = UUID()
    athlete.name = "John Doe"
    
    return StuntPositionPicker(
        role: .flyer,
        athletes: [athlete],
        selectedId: .constant(nil),
        onSelectionChange: { _ in },
        safeAthlete: { _ in nil },
        isAthleteSelectedInOtherPosition: { _, _ in false }
    )
    .padding()
}
