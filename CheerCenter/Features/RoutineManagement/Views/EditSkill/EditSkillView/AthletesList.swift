//
//  AthletesList.swift
//  CheerCenter
//
//  Created by Ian Richardson on 1/9/26.
//

import CoreData
import SwiftUI

/// List of athletes assigned to a skill
struct AthletesList: View {
    let athletes: [Athlete]

    var body: some View {
        VStack(spacing: 8) {
            ForEach(athletes, id: \.id) { athlete in
                HStack {
                    Image(systemName: "person.fill")
                        .foregroundColor(.accentColor)
                        .frame(width: 20)

                    Text(athlete.name ?? "Unknown")
                        .font(.subheadline)

                    Spacer()
                }
                .padding(.vertical, 4)
            }
        }
    }
}
