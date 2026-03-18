//
//  SkillAthleteRowView.swift
//  CheerCenter
//
//  Created by Ian Richardson on 1/9/26.
//

import CoreData
import SwiftUI

/// Row displaying an athlete in the skill tree
struct SkillAthleteRowView: View {
    let athlete: Athlete

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "person.fill")
                .font(.caption2)
                .foregroundColor(.secondary)
                .frame(width: 20)
                .accessibilityHidden(true)

            Text(athlete.name ?? "Unnamed Athlete")
                .font(.caption)
                .foregroundColor(.secondary)

            Spacer()
        }
        .padding(.vertical, 4)
        .padding(.horizontal, 4)
        .accessibilityElement(children: .combine)
    }
}
