import SwiftUI
import CoreData

struct EditSectionView: View {
    let section: Section
    @Environment(\.dismiss) private var dismiss
    @StateObject private var routineViewModel = RoutineViewModel()
    @State private var sectionNumber: Int
    
    init(section: Section) {
        self.section = section
        // Extract number from section name like "Section 1" -> 1
        let sectionName = section.name ?? "Section 1"
        let number = Int(sectionName.replacingOccurrences(of: "Section ", with: "")) ?? 1
        self._sectionNumber = State(initialValue: number)
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Section Number")
                        .font(.headline)
                    
                    Stepper("Section \(sectionNumber)", value: $sectionNumber, in: 1...20)
                        .padding()
                        .background(Color(UIColor.systemGray6))
                        .cornerRadius(8)
                }
                .padding(.horizontal)
                
                VStack(alignment: .leading, spacing: 8) {
                    Text("Section Order")
                        .font(.headline)
                    
                    Text("Order: \(section.order)")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    
                    Text("Sections are ordered automatically based on when they were created. To reorder, delete and recreate sections in the desired order.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(8)
                .padding(.horizontal)
                
                Spacer()
            }
            .navigationTitle("Edit Section")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        saveChanges()
                    }
                }
            }
        }
    }
    
    private func saveChanges() {
        section.name = "Section \(sectionNumber)"
        
        do {
            try section.managedObjectContext?.save()
            dismiss()
        } catch {
            print("Failed to save section: \(error)")
        }
    }
}

#Preview {
    let context = PersistenceController.shared.container.viewContext
    let section = Section(context: context)
    section.id = UUID()
    section.name = "Opening"
    section.order = 0
    
    return EditSectionView(section: section)
}
