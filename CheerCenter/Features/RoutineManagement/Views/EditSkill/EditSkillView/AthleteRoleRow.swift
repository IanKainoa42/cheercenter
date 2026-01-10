//
//  AthleteRoleRow.swift
//  CheerCenter
//
//  Created by Ian Richardson on 1/9/26.
//

import CoreData
import SwiftUI

/// Row displaying an athlete's role within a stunt group
struct AthleteRoleRow: View {
    let role: String
    let athlete: Athlete

    var body: some View {
        HStack {
            Text(role)
                .font(.caption)
                .foregroundColor(.secondary)
                .frame(width: 80, alignment: .leading)

            Text(athlete.name ?? "Unknown")
                .font(.caption)
        }
    }
}
