//
//  AthleteSkillSelectionView+Header.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import SwiftUI

struct AthleteSkillSelectionHeader: View {
    let athlete: Athlete
    @Binding var selectedSection: String
    @Binding var searchText: String
    let availableSections: [String]
    let teamLevel: Int
    
    var body: some View {
        VStack(spacing: 16) {
            Text("Add Skill to \(AthleteNameFormatter.shortName(for: athlete))")
                .font(.title2)
                .fontWeight(.semibold)
            
            Text("Level \(teamLevel) Skills")
                .font(.headline)
                .foregroundColor(.secondary)
                .padding(.horizontal)
            
            // Section Picker
            VStack(alignment: .leading, spacing: 8) {
                Text("Select Section")
                    .font(.headline)
                
                Picker("Section", selection: $selectedSection) {
                    Text("Choose section...")
                        .tag("")
                    ForEach(availableSections, id: \.self) { section in
                        Text(section)
                            .tag(section)
                    }
                }
                .pickerStyle(MenuPickerStyle())
            }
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
            .background(Color.gray.opacity(0.1))
            .cornerRadius(10)
            .padding(.horizontal)
        }
        .padding()
        .background(Color.white)
    }
}

#Preview {
    let context = PersistenceController.preview.container.viewContext
    let athlete = Athlete(context: context)
    athlete.name = "John Doe"
    
    return AthleteSkillSelectionHeader(
        athlete: athlete,
        selectedSection: .constant("Stunts"),
        searchText: .constant(""),
        availableSections: ["Opening", "Stunts", "Tumbling", "Pyramid", "Closing"],
        teamLevel: 1 // Pass teamLevel
    )
}
