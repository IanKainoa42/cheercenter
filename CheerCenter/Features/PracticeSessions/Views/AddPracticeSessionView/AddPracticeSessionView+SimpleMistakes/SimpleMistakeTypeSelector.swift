//
//  SimpleMistakeTypeSelector.swift
//  CheerCenter
//
//  Created by Ian Richardson on 1/9/26.
//

import CoreData
import Foundation
import SwiftUI

/// Horizontal scrollable selector for common mistake types
struct SimpleMistakeTypeSelector: View {
    let onMistakeAdded: (PerformanceStatus) -> Void

    private var mistakeTypes: [PerformanceStatus] {
        [
            .buildingFall,
            .athleteFall,
            .majorBuildingFall,
            .majorAthleteFall,
            .buildingBobble,
            .missedSkill,
        ]
    }

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(mistakeTypes, id: \.self) { mistakeType in
                    Button(action: {
                        onMistakeAdded(mistakeType)
                    }) {
                        VStack(spacing: 4) {
                            Text(mistakeType.rawValue)
                                .font(.caption)
                                .fontWeight(.medium)
                            Text(mistakeType.recommendedDeduction.formatted(.number.precision(.fractionLength(2))))
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .frame(minHeight: 44)
                        .background(Color.red.opacity(0.1))
                        .foregroundColor(.red)
                        .cornerRadius(8)
                    }
                    .accessibilityLabel("Add \(mistakeType.rawValue), \(mistakeType.recommendedDeduction.formatted(.number.precision(.fractionLength(2)))) points")
                    .accessibilityHint("Adds this mistake to the session")
                }
            }
            .padding(.vertical, 4)
        }
    }
}
