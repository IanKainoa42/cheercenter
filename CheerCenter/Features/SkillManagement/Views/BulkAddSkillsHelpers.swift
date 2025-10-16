import CoreData
import Foundation
import SwiftUI

public struct BulkAddSkillsHeaderView: View {
    @Binding var selectedCategory: NSManagedObject?
    var availableCategories: [NSManagedObject]
    @Binding var searchText: String
    var teamLevel: Int
    let onSearchTap: (() -> Void)?
    
    public init(
        selectedCategory: Binding<NSManagedObject?>,
        availableCategories: [NSManagedObject],
        searchText: Binding<String>,
        teamLevel: Int,
        onSearchTap: (() -> Void)? = nil
    ) {
        self._selectedCategory = selectedCategory
        self.availableCategories = availableCategories
        self._searchText = searchText
        self.teamLevel = teamLevel
        self.onSearchTap = onSearchTap
    }

    public var body: some View {
        VStack(spacing: 16) {
            Text("Add Official Skills")
                .font(.title3)
                .fontWeight(.semibold)

            Text("Level \(teamLevel) Skills")
                .font(.callout)
                .foregroundColor(.secondary)

            Picker("Category", selection: $selectedCategory) {
                Text("All Categories").tag(nil as NSManagedObject?)
                ForEach(availableCategories, id: \.objectID) { category in
                    Text(category.value(forKey: "name") as? String ?? "Unknown")
                        .tag(category as NSManagedObject?)
                }
            }
            .pickerStyle(MenuPickerStyle())

            HStack {
                Image(systemName: "magnifyingglass").foregroundColor(.secondary)
                if #available(iOS 15.0, macOS 12.0, *) {
                    TextField("Search skills...", text: $searchText)
                        .textInputAutocapitalization(.words)
                        .autocorrectionDisabled()
                        .onTapGesture {
                            onSearchTap?()
                        }
                } else {
                    TextField("Search skills...", text: $searchText)
                        .autocapitalization(.words)
                        .autocorrectionDisabled()
                        .onTapGesture {
                            onSearchTap?()
                        }
                }
            }
            .padding()
            #if os(iOS)
            .background(Color(UIColor.systemGray6))
            #else
            .background(Color.gray.opacity(0.12))
            #endif
            .cornerRadius(10)
        }
        .padding()
        #if os(iOS)
        .background(Color(UIColor.systemBackground))
        #endif
    }
}

struct BulkAddSkillsHelpers {
    static func getDefaultCategory(for sectionName: String) -> String {
        let lowered = sectionName.lowercased()
        if lowered.contains("running tumbling") {
            return "Running Tumbling"
        } else if lowered.contains("standing tumbling") {
            return "Standing Tumbling"
        } else if lowered.contains("stunt") {
            return "Stunts - Combination/Other"
        } else if lowered.contains("toss") {
            return "Tosses"
        } else {
            return "All"
        }
    }
    
    static func skillKey(for skill: OfficialSkill) -> String {
        "\(skill.name)|\(skill.difficulty)|\(skill.category)"
    }

    static func difficultyColor(for skill: OfficialSkill) -> Color {
        switch skill.difficulty {
        case "Level Appropriate": return .green
        case "Advanced Level Appropriate": return .orange
        case "Elite Level Appropriate": return .red
        default: return .gray
        }
    }
}
