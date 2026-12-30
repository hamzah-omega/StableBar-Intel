import Perception
import SwiftUI

/// Saves when editing ends rather than as you type, so a comma typed before the next name stays in the field.
struct NameListField: View {
    @BodyTracking private var tracked
    let title: String
    let prompt: String
    let names: [String]
    let save: ([String]) -> Void
    @State private var text = ""
    @FocusState private var focused: Bool

    var body: some View { tracked {
        TextField(title, text: $text, prompt: Text(prompt))
            .labelsHidden()
            .frame(width: 220)
            .focused($focused)
            .onSubmit(commit)
            .onAppear { text = names.joined(separator: ", ") }
            .onChanged(of: names) { if !focused { text = names.joined(separator: ", ") } }
            .onChanged(of: focused) { if !focused { commit() } }
    } }

    private func commit() {
        guard text != names.joined(separator: ", ") else { return }
        let typed = text.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        if typed != names { save(typed) }
    }
}
