import SwiftUI

struct SkillSelectionView: View {
    let currentTeamLevel: Int
    let categories: [String]
    @Binding var selectedCategory: String
    @Binding var searchText: String
    @FocusState var isSearchFieldFocused: Bool
    
    var body: some View {
        VStack(spacing: 16) {
            Text(NSLocalizedString("Select New Level \(currentTeamLevel) Skill", comment: "Title for skill selection section"))
                .font(.title2)
                .fontWeight(.semibold)
            
            // Category Picker
            Picker(NSLocalizedString("Category", comment: "Category picker label"), selection: $selectedCategory) {
                ForEach(categories, id: \.self) { category in
                    Text(category)
                        .tag(category)
                }
            }
            .pickerStyle(MenuPickerStyle())
            .padding(.horizontal)
            
            // Search Bar
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.secondary)
                    .accessibilityHidden(true)
                TextField(NSLocalizedString("Search skills...", comment: "Search field placeholder"), text: $searchText)
                    .focused($isSearchFieldFocused)
                    .accessibilityLabel("Search skills")
                    .submitLabel(.search)
                    .textInputAutocapitalization(.words)
                    .autocorrectionDisabled()
                    .onTapGestureWithHaptic(.light) {
                        // Search bar tapped - haptic feedback provided
                    }
                    .onSubmit {
                        // Dismiss keyboard when search is submitted
                        isSearchFieldFocused = false
                    }

                if !searchText.isEmpty {
                    Button(action: {
                        searchText = ""
                        isSearchFieldFocused = true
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
            .background(Color.gray.opacity(0.1))
            .cornerRadius(AppConfiguration.UI.mediumCornerRadius)
            .padding(.horizontal)
        }
        .padding()
        .background(Color.clear)
    }
}
