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
                    .accessibilityHidden(true)
                TextField("Search skills...", text: $searchText)
                    .textInputAutocapitalization(.words)
                    .autocorrectionDisabled()
                    .accessibilityLabel("Search skills")
                    .submitLabel(.search)
                if !searchText.isEmpty {
                    Button(action: {
                        searchText = ""
                    }) {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.secondary)
                    }
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
                    .accessibilityLabel("Clear search")
                }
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
