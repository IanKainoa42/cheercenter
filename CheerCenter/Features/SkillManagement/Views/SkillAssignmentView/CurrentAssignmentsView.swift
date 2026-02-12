//
//  CurrentAssignmentsView.swift
//  CheerCenter
//
//  Created by Ian Richardson on 1/9/26.
//

import SwiftUI

/// Container for current assignments with count badge
struct CurrentAssignmentsView<Content: View>: View {
    let assignmentCount: Int
    let content: Content

    init(assignmentCount: Int, @ViewBuilder content: () -> Content) {
        self.assignmentCount = assignmentCount
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Current Assignments")
                    .font(.headline)

                Spacer()

                Text("\(assignmentCount) assigned")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }

            content
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: AppConfiguration.UI.mediumCornerRadius)
                .fill(Color.gray.opacity(0.1))
        )
    }
}
