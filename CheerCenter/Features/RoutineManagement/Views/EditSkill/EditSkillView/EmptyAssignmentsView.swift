//
//  EmptyAssignmentsView.swift
//  CheerCenter
//
//  Created by Ian Richardson on 1/9/26.
//

import SwiftUI

/// Empty state view for skills with no assignments
struct EmptyAssignmentsView: View {
    let isStuntSkill: Bool

    var body: some View {
        HStack {
            Image(systemName: isStuntSkill ? "person.3" : "person")
                .foregroundColor(.secondary)
            Text(isStuntSkill ? "No stunt groups assigned" : "No athletes assigned")
                .font(.subheadline)
                .foregroundColor(.secondary)
            Spacer()
        }
        .padding(.vertical, 8)
    }
}
