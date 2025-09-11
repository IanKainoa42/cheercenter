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
                    VStack(spacing: 24) {
                        Image(systemName: "list.bullet.rectangle")
                            .font(.system(size: 64))
                            .foregroundColor(.secondary.opacity(0.7))

                        VStack(spacing: 8) {
                            Text("No sections yet")
                                .font(.title2)
                                .fontWeight(.semibold)
                                .foregroundColor(.primary)

                            Text("Add sections to organize your routine into manageable parts")
                                .font(.body)
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 32)
                        }

                        Button(action: {
                            showingAddSection = true
                        }) {
                            Label("Add First Section", systemImage: "plus")
                                .font(.headline)
                                .padding(.horizontal, 24)
                                .padding(.vertical, 12)
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                    }
                    .padding(.vertical, 48)
                    .padding(.horizontal)
                } else {
                    List {
                        ForEach(sections, id: \.objectID) { section in
                            NavigationLink(destination: SectionDetailView(section: section)) {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(section.name ?? "Unnamed Section")
                                        .font(.headline)

                                    Text("\(section.skills?.count ?? 0) skills")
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
