//
//  SkillTypeBadge.swift
//  CheerCenter
//
//  Created by Contributor.
//

import SwiftUI

public struct SkillTypeBadge: View {
    public let type: String

    public init(type: String) {
        self.type = type
    }

    public var body: some View {
        Text(displayTitle)
            .font(.caption2)
            .fontWeight(.bold)
            .padding(.horizontal, AppConfiguration.UI.smallPadding)
            .padding(.vertical, AppConfiguration.UI.smallPadding / 4)
            .background(badgeColor.opacity(0.2))
            .foregroundColor(badgeColor)
            .cornerRadius(AppConfiguration.UI.smallCornerRadius / 2)
            .overlay(
                RoundedRectangle(cornerRadius: AppConfiguration.UI.smallCornerRadius / 2)
                    .stroke(badgeColor.opacity(0.5), lineWidth: 1)
            )
    }

    private var displayTitle: String {
        type.replacingOccurrences(of: "/", with: " & ").uppercased()
    }

    private var badgeColor: Color {

        if type.localizedCaseInsensitiveContains("stunt") {
            return AppConfiguration.Colors.primary
        } else if type.localizedCaseInsensitiveContains("pyramid") {
            return .purple
        } else if type.localizedCaseInsensitiveContains("toss") {
            return .orange
        } else if type.localizedCaseInsensitiveContains("standing") {
            return .green
        } else if type.localizedCaseInsensitiveContains("running") {
            return .teal
        } else if type.localizedCaseInsensitiveContains("jump") {
            return .pink
        } else if type.localizedCaseInsensitiveContains("dance") {
            return .red
        } else {
            return .gray
        }
    }
}

struct SkillTypeBadge_Previews: PreviewProvider {
    static var previews: some View {
        VStack {
            SkillTypeBadge(type: "Stunt")
            SkillTypeBadge(type: "Pyramid")
            SkillTypeBadge(type: "Toss")
            SkillTypeBadge(type: "Standing Tumbling")
            SkillTypeBadge(type: "Running Tumbling")
            SkillTypeBadge(type: "Jumps")
            SkillTypeBadge(type: "Unknown")
        }
        .padding()
    }
}
