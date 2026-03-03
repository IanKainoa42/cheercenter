import SwiftUI

struct SkillCategoryTabsView: View {
    let categories: [String]
    @Binding var selectedTab: Int

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 0) {
                ForEach(Array(categories.enumerated()), id: \.offset) {
                    index, category in
                    Button(action: {
                        selectedTab = index
                    }) {
                        Text(category)
                            .font(.subheadline)
                            .fontWeight(selectedTab == index ? .semibold : .regular)
                            .foregroundColor(
                                selectedTab == index
                                    ? .white
                                    : (category == "All"
                                        ? .primary : SkillCategoryConstants.color(for: category))
                            )
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(
                                RoundedRectangle(cornerRadius: AppConfiguration.UI.smallCornerRadius)
                                    .fill(
                                        selectedTab == index
                                            ? (category == "All"
                                                ? AppConfiguration.Colors.primary
                                                : SkillCategoryConstants.color(for: category))
                                            : Color.clear)
                            )
                    }
                    .padding(.horizontal, 2)
                }
            }
            .padding(.horizontal)
        }
        .padding(.vertical, 8)
        .background(Color.gray.opacity(0.1))
    }
}
