//
//  AthleteSkillSelectionView+CategoryTabs.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import SwiftUI

struct AthleteSkillSelectionCategoryTabs: View {
    @Binding var selectedTab: Int
    let mainCategories: [String]
    
    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 0) {
                ForEach(Array(mainCategories.enumerated()), id: \.offset) { index, category in
                    Button(action: {
                        selectedTab = index
                    }) {
                        Text(category)
                            .font(.subheadline)
                            .fontWeight(selectedTab == index ? .semibold : .regular)
                            .foregroundColor(selectedTab == index ? .white : .primary)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(selectedTab == index ? Color.blue : Color.clear)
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

#Preview {
    AthleteSkillSelectionCategoryTabs(
        selectedTab: .constant(0),
        mainCategories: ["All", "Stunts", "Tosses", "Standing Tumbling", "Running Tumbling", "Jumps", "Pyramid"]
    )
}
