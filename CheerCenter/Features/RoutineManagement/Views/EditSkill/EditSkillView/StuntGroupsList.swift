//
//  StuntGroupsList.swift
//  CheerCenter
//
//  Created by Ian Richardson on 1/9/26.
//

import CoreData
import SwiftUI

/// List of stunt groups assigned to a skill
struct StuntGroupsList: View {
    let stuntGroups: [StuntGroup]

    var body: some View {
        VStack(spacing: 12) {
            ForEach(stuntGroups, id: \.id) { group in
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Image(systemName: "person.3.fill")
                            .foregroundColor(.purple)
                        Text(group.name ?? "Unnamed Group")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                        Spacer()
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        if let flyer = group.flyer {
                            AthleteRoleRow(role: "Flyer", athlete: flyer)
                        }
                        if let mainBase = group.mainBase {
                            AthleteRoleRow(role: "Main Base", athlete: mainBase)
                        }
                        if let sideBase = group.sideBase {
                            AthleteRoleRow(role: "Side Base", athlete: sideBase)
                        }
                        if let frontSpot = group.frontSpot {
                            AthleteRoleRow(role: "Front Spot", athlete: frontSpot)
                        }
                        if let spotter = group.spotter {
                            AthleteRoleRow(role: "Spotter", athlete: spotter)
                        }
                    }
                    .padding(.leading, 24)
                }
                .padding(.vertical, 8)
                .padding(.horizontal, 12)
                .background(Color.purple.opacity(0.05))
                .cornerRadius(AppConfiguration.UI.smallCornerRadius)
            }
        }
    }
}
