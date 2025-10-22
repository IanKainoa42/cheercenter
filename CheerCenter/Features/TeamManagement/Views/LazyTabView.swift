import SwiftUI

/// A view that defers the loading of its content until its tab is selected.
/// It shows a placeholder until the `selection` matches the `tag` for the first time.
struct LazyTabView<Content: View, Placeholder: View, Selection: Hashable>: View {
    @Binding var selection: Selection
    let tag: Selection
    
    @ViewBuilder let content: () -> Content
    @ViewBuilder let placeholder: () -> Placeholder
    
    @State private var isLoaded = false

    var body: some View {
        // The content will be loaded if it has been loaded before OR if the tab is currently selected.
        if isLoaded || selection == tag {
            content()
                .onAppear {
                    // Once the content appears, mark it as loaded permanently.
                    isLoaded = true
                }
        } else {
            placeholder()
        }
    }
}