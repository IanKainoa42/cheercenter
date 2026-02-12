import SwiftUI

struct AddSkillHeaderView: View {
    let sequence: Skill
    let selectedSkill: OfficialSkill?
    @Binding var selectedCategory: SkillCategory?
    let availableCategories: [SkillCategory]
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
                .cornerRadius(AppConfiguration.UI.smallCornerRadius)
                .padding(.horizontal)
            }

            // Category Picker
            Picker("Category", selection: $selectedCategory) {
                Text("All Categories")
                    .tag(nil as SkillCategory?)
                ForEach(availableCategories, id: \.objectID) { category in
                    Text(category.name ?? "Unknown")
                        .tag(category as SkillCategory?)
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
                .background(AppConfiguration.Colors.secondaryBackground)
            #else
                .background(Color.gray.opacity(0.12))
            #endif
            .cornerRadius(AppConfiguration.UI.mediumCornerRadius)
            .padding(.horizontal)
        }
        .padding()
        #if os(iOS)
            .background(AppConfiguration.Colors.background)
        #else
            .background(Color.clear)
        #endif
    }
}
