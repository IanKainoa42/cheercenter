import SwiftUI

/// View component for displaying skill counts by category and difficulty level
struct SkillCountersView: View {
    let skillCounts: [CategorySkillCount]
    @State private var expandedCategories: Set<String> = []
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Skill Breakdown")
                .font(.headline)
                .padding(.horizontal)
            
            if skillCounts.isEmpty {
                EmptySkillCountersView()
            } else {
                LazyVStack(spacing: 8) {
                    ForEach(skillCounts) { categoryCount in
                        if categoryCount.hasSkills {
                            CategorySkillCounterView(
                                categoryCount: categoryCount,
                                isExpanded: expandedCategories.contains(categoryCount.categoryName)
                            ) {
                                toggleExpansion(for: categoryCount.categoryName)
                            }
                        }
                    }
                }
                .padding(.horizontal)
            }
        }
    }
    
    private func toggleExpansion(for categoryName: String) {
        withAnimation(.easeInOut(duration: 0.2)) {
            if expandedCategories.contains(categoryName) {
                expandedCategories.remove(categoryName)
            } else {
                expandedCategories.insert(categoryName)
            }
        }
    }
}

/// Individual category skill counter view
struct CategorySkillCounterView: View {
    let categoryCount: CategorySkillCount
    let isExpanded: Bool
    let onTap: () -> Void
    
    var body: some View {
        VStack(spacing: 0) {
            // Category header
            Button(action: onTap) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(categoryCount.categoryName)
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .foregroundColor(.primary)
                        
                        Text("\(categoryCount.total) total skills")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    
                    Spacer()
                    
                    HStack(spacing: 12) {
                        // Quick stats
                        SkillCountBadge(
                            count: categoryCount.levelAppropriate,
                            level: "Level",
                            color: .blue
                        )
                        SkillCountBadge(
                            count: categoryCount.advanced,
                            level: "Advanced",
                            color: .orange
                        )
                        SkillCountBadge(
                            count: categoryCount.elite,
                            level: "Elite",
                            color: .red
                        )
                    }
                    
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color.gray.opacity(0.1))
                )
            }
            .buttonStyle(PlainButtonStyle())
            
            // Expanded details
            if isExpanded {
                VStack(spacing: 8) {
                    Divider()
                        .padding(.horizontal, 16)
                    
                    HStack(spacing: 20) {
                        SkillDetailView(
                            count: categoryCount.levelAppropriate,
                            level: "Level Appropriate",
                            color: .blue
                        )
                        
                        SkillDetailView(
                            count: categoryCount.advanced,
                            level: "Advanced",
                            color: .orange
                        )
                        
                        SkillDetailView(
                            count: categoryCount.elite,
                            level: "Elite",
                            color: .red
                        )
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 12)
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
    }
}

/// Badge showing skill count for a specific level
struct SkillCountBadge: View {
    let count: Int
    let level: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 2) {
            Text("\(count)")
                .font(.caption)
                .fontWeight(.bold)
                .foregroundColor(.white)
                .frame(minWidth: 20, minHeight: 20)
                .background(
                    Circle()
                        .fill(color)
                )
            
            Text(level)
                .font(.caption2)
                .foregroundColor(.secondary)
        }
    }
}

/// Detailed view for expanded skill counts
struct SkillDetailView: View {
    let count: Int
    let level: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 4) {
            Text("\(count)")
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(color)
            
            Text(level)
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
    }
}

/// Empty state view when no skills are present
struct EmptySkillCountersView: View {
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "list.bullet.rectangle")
                .font(.system(size: 40))
                .foregroundColor(.gray)
            
            Text("No Skills Added")
                .font(.headline)
                .foregroundColor(.secondary)
            
            Text("Add skills to your routine to see skill breakdown by category and difficulty level.")
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
        }
        .padding(.vertical, 32)
    }
}

// MARK: - Preview
struct SkillCountersView_Previews: PreviewProvider {
    static var previews: some View {
        let sampleCounts = [
            CategorySkillCount(
                categoryName: "Stunt",
                levelAppropriate: 8,
                advanced: 4,
                elite: 2
            ),
            CategorySkillCount(
                categoryName: "Toss",
                levelAppropriate: 6,
                advanced: 2,
                elite: 1
            ),
            CategorySkillCount(
                categoryName: "Standing Tumbling",
                levelAppropriate: 12,
                advanced: 6,
                elite: 3
            ),
            CategorySkillCount(
                categoryName: "Running Tumbling",
                levelAppropriate: 8,
                advanced: 4,
                elite: 2
            ),
            CategorySkillCount(
                categoryName: "Jump",
                levelAppropriate: 4,
                advanced: 2,
                elite: 0
            ),
            CategorySkillCount(
                categoryName: "Pyramid",
                levelAppropriate: 3,
                advanced: 1,
                elite: 0
            )
        ]
        
        ScrollView {
            SkillCountersView(skillCounts: sampleCounts)
        }
        .padding()
    }
}
