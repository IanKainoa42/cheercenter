import SwiftUI
import CoreData
import UIKit

/// Optimized skill list view with pagination and lazy loading
struct OptimizedSkillListView: View {
    let section: Section
    @State private var currentPage = 0
    @State private var isLoading = false
    @State private var skills: [Skill] = []
    
    private let pageSize = 20
    
    var body: some View {
        LazyVStack(spacing: 8) {
            ForEach(skills, id: \.objectID) { skill in
                OptimizedSkillRowView(skill: skill)
                    .onAppear {
                        if skill == skills.last {
                            loadNextPage()
                        }
                    }
            }
            
            if isLoading {
                ProgressView("Loading...")
                    .frame(maxWidth: .infinity)
                    .padding()
            }
        }
        .onAppear {
            loadInitialData()
        }
    }
    
    private func loadInitialData() {
        guard !isLoading else { return }
        
        isLoading = true
        loadSkills(page: 0) { fetchedSkills in
            DispatchQueue.main.async {
                self.skills = fetchedSkills
                self.currentPage = 0
                self.isLoading = false
            }
        }
    }
    
    private func loadNextPage() {
        guard !isLoading else { return }
        
        isLoading = true
        let nextPage = currentPage + 1
        
        loadSkills(page: nextPage) { fetchedSkills in
            DispatchQueue.main.async {
                self.skills.append(contentsOf: fetchedSkills)
                self.currentPage = nextPage
                self.isLoading = false
            }
        }
    }
    
    private func loadSkills(page: Int, completion: @escaping ([Skill]) -> Void) {
        guard let context = section.managedObjectContext else {
            completion([])
            return
        }
        
        let request: NSFetchRequest<Skill> = Skill.fetchRequest()
        request.predicate = NSPredicate(format: "section == %@", section)
        request.sortDescriptors = [NSSortDescriptor(key: "name", ascending: true)]
        request.fetchLimit = pageSize
        request.fetchOffset = page * pageSize
        
        context.perform {
            do {
                let fetchedSkills = try context.fetch(request)
                completion(fetchedSkills)
            } catch {
                print("Failed to fetch skills: \(error)")
                completion([])
            }
        }
    }
}

/// Optimized skill row view
struct OptimizedSkillRowView: View {
    let skill: Skill
    @State private var isExpanded = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(skill.name ?? "Unnamed Skill")
                        .font(.headline)
                        .lineLimit(isExpanded ? nil : 1)
                    
                    Text(skill.difficulty ?? "Unknown")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                if skill.isSequence {
                    Image(systemName: "arrow.right.circle")
                        .foregroundColor(.blue)
                }
                
                Button(action: { isExpanded.toggle() }) {
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .foregroundColor(.secondary)
                }
            }
            
            if isExpanded {
                VStack(alignment: .leading, spacing: 4) {
                    if let sequenceSkills = skill.sequenceSkills {
                        Text("Sequence: \(sequenceSkills)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    
                    if let athletes = skill.athletes, athletes.count > 0 {
                        Text("Athletes: \(athletes.count)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                .padding(.top, 4)
            }
        }
        .padding()
        .background(Color(UIColor.systemGray6))
        .cornerRadius(8)
    }
}

#Preview {
    let context = PersistenceController.shared.container.viewContext
    let section = Section(context: context)
    section.id = UUID()
    section.name = "Sample Section"
    section.order = 0
    
    return OptimizedSkillListView(section: section)
}
