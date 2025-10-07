//
//  SectionsSidebarView+EmptyState.swift
//  CheerCenter
//
//  Extracted empty state for SectionsSidebarView
//

import SwiftUI

struct SectionsSidebarEmptyState: View {
    let onAddFirstSection: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "rectangle.stack")
                .font(.system(size: 48))
                .foregroundColor(.secondary.opacity(0.7))

            Text("No Sections")
                .font(.headline)
                .foregroundColor(.secondary)

            Text("Add sections to organize your routine")
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)

            Button("Add First Section") {
                onAddFirstSection()
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.small)
            .accessibilityLabel("Add First Section")
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - Preview

struct SectionsSidebarEmptyState_Previews: PreviewProvider {
    static var previews: some View {
        SectionsSidebarEmptyState(onAddFirstSection: {})
            .previewLayout(.sizeThatFits)
            .padding()
    }
}

