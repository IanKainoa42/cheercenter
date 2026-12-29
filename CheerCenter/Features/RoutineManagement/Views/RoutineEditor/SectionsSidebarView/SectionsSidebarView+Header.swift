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
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .accessibilityAddTraits(.isHeader)

            Spacer()

            Button(action: onAdd) {
                BrandIconView(icon: .plus, size: 18, tint: BrandIconColor.onBrandFill)
                    .font(.title3)
                    .foregroundColor(.accentColor)
                    .accessibilityLabel("Add Section")
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 8)
        .padding(.vertical)
    }
}

// MARK: - Preview

struct SectionsSidebarHeader_Previews: PreviewProvider {
    static var previews: some View {
        SectionsSidebarHeader {}
            .previewLayout(.sizeThatFits)
            .padding()
    }
}
