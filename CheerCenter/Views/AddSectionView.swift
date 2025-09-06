import SwiftUI

struct AddSectionView: View {
    let routine: Routine
    @Binding var newSectionName: String
    @Environment(\.dismiss) private var dismiss
    @StateObject private var routineViewModel = RoutineViewModel()
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                TextField("Section Name", text: $newSectionName)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .padding()
                    .submitLabel(.done)
                    .onSubmit {
                        if !newSectionName.isEmpty {
                            routineViewModel.addSection(to: routine, name: newSectionName)
                            dismiss()
                        }
                    }
                
                VStack(alignment: .leading, spacing: 8) {
                    Text("Common section types:")
                        .font(.headline)
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text("• Standing Tumbling 1 & 2")
                        Text("• Running Tumbling 1 & 2")
                        Text("• Tosses")
                        Text("• Jumps")
                        Text("• Stunts")
                        Text("• Max Stunt")
                        Text("• Pyramid 1 & 2")
                        Text("• Dance")
                    }
                    .font(.caption)
                    .foregroundColor(.secondary)
                }
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(8)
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
                        routineViewModel.addSection(to: routine, name: newSectionName)
                        dismiss()
                    }
                    .disabled(newSectionName.isEmpty)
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
