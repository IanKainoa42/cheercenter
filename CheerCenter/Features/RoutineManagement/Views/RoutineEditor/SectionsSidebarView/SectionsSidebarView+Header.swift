//
//  SectionsSidebarView+Header.swift
//  CheerCenter
//
//  Extracted header for SectionsSidebarView
//

import SwiftUI

struct SectionsSidebarHeader: View {
    let onAdd: () -> Void

    var body: some View {
        HStack {
            Text("Sections")
                .font(.headline)
                .fontWeight(.semibold)

            Spacer()

            Button(action: onAdd) {
                Image(systemName: "plus.circle.fill")
                    .font(.title3)
                    .foregroundColor(.accentColor)
                    .accessibilityLabel("Add Section")
            }
            .buttonStyle(.plain)
        }
        .padding()
    }
}

// MARK: - Preview

struct SectionsSidebarHeader_Previews: PreviewProvider {
    static var previews: some View {
        SectionsSidebarHeader(onAdd: {})
            .previewLayout(.sizeThatFits)
            .padding()
    }
}

