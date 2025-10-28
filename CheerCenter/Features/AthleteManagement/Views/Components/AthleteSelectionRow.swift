//
//  AthleteSelectionRow.swift
//  CheerCenter
//
//  Created by Ian Richardson on 10/4/25.
//

import CoreData
import SwiftUI

/// Unified athlete selection row component with configurable styling
struct AthleteSelectionRow: View {
    let athlete: Athlete
    let isSelected: Bool
    let onToggle: () -> Void
    var selectionColor: Color = .blue
    var showFullName: Bool = false
    
    var body: some View {
        HStack {
            Button(action: onToggle) {
                HStack {
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .foregroundColor(isSelected ? selectionColor : .gray)
                        .font(.title2)
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text(showFullName ? (athlete.name ?? "Unknown Athlete") : AthleteNameFormatter.shortName(for: athlete))
                            .font(showFullName ? .headline : .body)
                            .fontWeight(isSelected ? .medium : .regular)
                            .foregroundColor(.primary)
                    }
                    
                    Spacer()
                }
            }
            .buttonStyle(PlainButtonStyle())
        }
        .contentShape(Rectangle())
        .onTapGesture {
            onToggle()
        }
        .padding(.vertical, 4)
    }
}
