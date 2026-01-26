import SwiftUI

/// Extension to create a non-optional Binding from an optional Binding.
/// Used to conditionally show views when an optional value exists.
/// Example usage: `if let driverBinding = Binding($category.participationDriver) { ... }`
extension Binding {
    init?(_ source: Binding<Value?>) {
        guard let wrappedValue = source.wrappedValue else {
            return nil
        }
        self.init(
            get: { source.wrappedValue ?? wrappedValue },
            set: { source.wrappedValue = $0 }
        )
    }
}
