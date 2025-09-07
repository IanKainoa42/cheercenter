import SwiftUI
import CoreData

struct AddSectionView: View {
    let routine: Routine
    @Binding var newSectionName: String
    @Environment(\.dismiss) private var dismiss
    @StateObject private var routineViewModel = RoutineViewModel()
    @State private var sectionNumber: Int = 1
    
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
                    Text("Section Info")
                        .font(.headline)
                    
                    Text("Sections are numbered and can contain any combination of skills (tumbling, stunts, jumps, etc.)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .padding()
                        .background(Color(UIColor.systemGray6))
                        .cornerRadius(8)
                }
                .padding(.horizontal)
                
                Spacer()
            }
            .navigationTitle("Add Section")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Add") {
                        let sectionName = "Section \(sectionNumber)"
                        newSectionName = sectionName
                        routineViewModel.addSection(to: routine, name: sectionName)
                        dismiss()
                    }
                }
            }
        }
    }
}

#Preview {
    let context = PersistenceController.shared.container.viewContext
    let routine = Routine(context: context)
    routine.id = UUID()
    routine.createdDate = Date()
    
    return AddSectionView(routine: routine, newSectionName: .constant(""))
        .environmentObject(RoutineViewModel())
}
