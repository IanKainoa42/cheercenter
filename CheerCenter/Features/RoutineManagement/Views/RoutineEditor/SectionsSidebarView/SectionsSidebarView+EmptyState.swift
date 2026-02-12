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
        EmptyStateView(
            systemImage: "rectangle.stack",
            title: "No Sections",
            message: "Add sections to organize your routine",
            actionTitle: "Add First Section",
            action: onAddFirstSection
        )
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - Preview

struct SectionsSidebarEmptyState_Previews: PreviewProvider {
    static var previews: some View {
        SectionsSidebarEmptyState {}
            .previewLayout(.sizeThatFits)
            .padding()
    }
}
