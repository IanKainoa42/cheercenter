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
        CompactEmptyStateView(
            message: isStuntSkill ? "No stunt groups assigned" : "No athletes assigned",
            systemImage: isStuntSkill ? "person.3" : "person",
            style: .plain
        )
        .padding(.vertical, 8)
    }
}
