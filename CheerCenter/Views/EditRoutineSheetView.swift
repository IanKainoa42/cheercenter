import SwiftUI
import CoreData

struct EditRoutineSheetView: View {
    let routine: Routine
    @Environment(\.dismiss) private var dismiss
    @StateObject private var routineViewModel = RoutineViewModel()
    @State private var showingAddSection = false
    @State private var newSectionName = ""
    
    @FetchRequest private var sections: FetchedResults<Section>
    
    init(routine: Routine) {
        self.routine = routine
        self._sections = FetchRequest<Section>(
            sortDescriptors: [NSSortDescriptor(key: "order", ascending: true)],
            predicate: NSPredicate(format: "routine == %@", routine)
        )
    }
    
    var body: some View {
        NavigationView {
            VStack {
                if sections.isEmpty {
                    VStack(spacing: 20) {
                        Image(systemName: "list.bullet.rectangle")
                            .font(.system(size: 60))
                            .foregroundColor(.secondary)
                        
                        Text("No sections yet")
                            .font(.title2)
                            .foregroundColor(.secondary)
                        
                        Text("Add sections to build your routine")
                            .font(.body)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                        
                        Button("Add First Section") {
                            showingAddSection = true
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    .padding()
                } else {
                    List {
                        ForEach(sections, id: \.objectID) { section in
                            NavigationLink(destination: SectionDetailView(section: section)) {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(section.value(forKey: "name") as? String ?? "Unnamed Section")
                                        .font(.headline)
                                    
                                    Text("\((section.value(forKey: "skills") as? Set<NSManagedObject>)?.count ?? 0) skills")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                                .padding(.vertical, 4)
                            }
                        }
                        .onDelete(perform: deleteSections)
                    }
                }
            }
            .navigationTitle("Edit Routine")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Done") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Add Section") {
                        showingAddSection = true
                    }
                }
            }
        }
        .sheet(isPresented: $showingAddSection) {
            AddSectionView(routine: routine, newSectionName: $newSectionName)
        }
    }
    
    private func deleteSections(offsets: IndexSet) {
        for index in offsets {
            routineViewModel.deleteSection(sections[index])
        }
    }
}

#Preview {
    let context = PersistenceController.shared.container.viewContext
    let routine = Routine(context: context)
    routine.id = UUID()
    routine.createdDate = Date()
    
    return EditRoutineSheetView(routine: routine)
}
