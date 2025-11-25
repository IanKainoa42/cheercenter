import CoreData
import SwiftUI

struct AddSkillHeaderView: View {
    let sequence: Skill
    let selectedSkill: OfficialSkill?
    @Binding var selectedCategory: NSManagedObject?
    let availableCategories: [NSManagedObject]
    @Binding var searchText: String

    var body: some View {
        VStack(spacing: 16) {
            Text("Add Skill to Sequence")
                .font(.title2)
                .fontWeight(.semibold)

            Text("Sequence: \(sequence.name ?? "Unknown")")
                .font(.headline)
                .foregroundColor(.secondary)
                .padding(.horizontal)

            if let selectedSkill = selectedSkill {
                HStack {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                    Text("Selected: \(selectedSkill.name)")
                        .font(.subheadline)
                        .fontWeight(.medium)
                }
                .padding(.horizontal)
                .padding(.vertical, 8)
                .background(Color.green.opacity(0.1))
                .cornerRadius(8)
                .padding(.horizontal)
            }

            // Category Picker
            Picker("Category", selection: $selectedCategory) {
                Text("All Categories")
                    .tag(nil as NSManagedObject?)
                ForEach(availableCategories, id: \.objectID) { category in
                    Text(category.value(forKey: "name") as? String ?? "Unknown")
                        .tag(category as NSManagedObject?)
                }
            }
            .pickerStyle(MenuPickerStyle())
            .padding(.horizontal)

            // Search Bar
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.secondary)
                TextField("Search skills...", text: $searchText)
                    .textInputAutocapitalization(.words)
                    .autocorrectionDisabled()
            }
            .padding()
            #if os(iOS)
                .background(Color(UIColor.systemGray6))
            #else
                .background(Color.gray.opacity(0.12))
            #endif
            .cornerRadius(10)
            .padding(.horizontal)
        }
        .padding()
        #if os(iOS)
            .background(Color(UIColor.systemBackground))
        #else
            .background(Color.clear)
        #endif
    }
}
