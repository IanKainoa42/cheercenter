import Combine
import Foundation
import SwiftUI
import SwiftIanKit

struct DebouncedTextField: View {
    @Binding var text: String
    var placeholder: String
    var delay: Double = 0.5

    @StateObject private var debouncer: TextDebouncer

    init(text: Binding<String>, placeholder: String, delay: Double = 0.5) {
        _text = text
        self.placeholder = placeholder
        self.delay = delay
        _debouncer = StateObject(
            wrappedValue: TextDebouncer(initialText: text.wrappedValue, delay: delay))
    }

    var body: some View {
        TextField(placeholder, text: $debouncer.input)
            .onReceive(debouncer.$output) { newValue in
                text = newValue
            }
            .onAppear {
                debouncer.input = text
            }
    }
}

class TextDebouncer: ObservableObject {
    @Published var input: String = ""
    @Published var output: String = ""

    private var cancellables = Set<AnyCancellable>()

    init(initialText: String, delay: Double) {
        self.input = initialText
        self.output = initialText

        $input
            .debounce(for: .seconds(delay), scheduler: RunLoop.main)
            .sink { [weak self] in
                self?.output = $0
            }
            .store(in: &cancellables)
    }
}
