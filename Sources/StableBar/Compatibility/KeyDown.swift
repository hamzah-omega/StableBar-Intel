import AppKit
import SwiftUI

/// A key pressed while a view has the keyboard, as SwiftUI's own from macOS 14 describes it.
struct KeyPress {
    enum Key: Equatable {
        case upArrow, downArrow, leftArrow, rightArrow, space, `return`, other

        init(_ event: NSEvent) {
            self = switch event.keyCode {
            case 126: .upArrow
            case 125: .downArrow
            case 123: .leftArrow
            case 124: .rightArrow
            case 49: .space
            case 36, 76: .return
            default: .other
            }
        }
    }

    enum Result {
        case handled, ignored
    }

    struct Phases: OptionSet {
        let rawValue: Int
        static let down = Phases(rawValue: 1)
        static let `repeat` = Phases(rawValue: 2)
    }

    let key: Key
    let modifiers: EventModifiers

    init(_ event: NSEvent) {
        key = Key(event)
        var modifiers: EventModifiers = []
        for (flag, modifier) in [(NSEvent.ModifierFlags.shift, EventModifiers.shift), (.option, .option), (.command, .command), (.control, .control)]
        where event.modifierFlags.contains(flag) { modifiers.insert(modifier) }
        self.modifiers = modifiers
    }
}

extension View {
    /// `onKeyPress(keys:phases:action:)` of macOS 14.
    @MainActor func onKeyDown(keys: [KeyPress.Key], phases: KeyPress.Phases = [.down, .repeat],
                              action: @escaping @MainActor (KeyPress) -> KeyPress.Result) -> some View {
        modifier(KeyDownModifier(keys: keys, phases: phases, action: action))
    }

    @MainActor func onKeyDown(_ key: KeyPress.Key, action: @escaping @MainActor () -> KeyPress.Result) -> some View {
        onKeyDown(keys: [key]) { _ in action() }
    }

    @MainActor func onKeyDown(_ key: KeyPress.Key, phases: KeyPress.Phases,
                              action: @escaping @MainActor (KeyPress) -> KeyPress.Result) -> some View {
        onKeyDown(keys: [key], phases: phases, action: action)
    }
}

private struct KeyDownModifier: ViewModifier {
    let keys: [KeyPress.Key]
    let phases: KeyPress.Phases
    let action: @MainActor (KeyPress) -> KeyPress.Result
    @FocusState private var focused: Bool

    func body(content: Content) -> some View {
        content.focused($focused).background(KeyDownMonitor(modifier: self, focused: focused))
    }

    @MainActor func handles(_ event: NSEvent) -> Bool {
        let press = KeyPress(event)
        guard keys.contains(press.key), phases.contains(event.isARepeat ? .repeat : .down) else { return false }
        return action(press) == .handled
    }
}

/// Hands the window's key presses to the view it's behind while that has the keyboard: SwiftUI's focus is on it, or a text
/// field inside it is being edited.
private struct KeyDownMonitor: NSViewRepresentable {
    let modifier: KeyDownModifier
    let focused: Bool

    func makeNSView(context: Context) -> KeyDownView { KeyDownView() }

    func updateNSView(_ view: KeyDownView, context: Context) {
        view.handles = modifier.handles
        view.focused = focused
    }

    static func dismantleNSView(_ view: KeyDownView, coordinator: ()) { view.stop() }
}

private final class KeyDownView: NSView {
    var handles: ((NSEvent) -> Bool)?
    var focused = false
    private var monitor: Any?

    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        stop()
        guard window != nil else { return }
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            let handled = MainActor.assumeIsolated { self?.takes(event) ?? false }
            return handled ? nil : event
        }
    }

    func stop() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
    }

    private func takes(_ event: NSEvent) -> Bool {
        guard let window, event.window === window, focused || editsInside(window) else { return false }
        // An input method that's composing keeps its keys.
        if let text = window.firstResponder as? NSTextView, text.hasMarkedText() { return false }
        return handles?(event) ?? false
    }

    private func editsInside(_ window: NSWindow) -> Bool {
        guard let text = window.firstResponder as? NSTextView else { return false }
        let edited = text.convert(text.visibleRect, to: nil)
        return convert(bounds, to: nil).contains(CGPoint(x: edited.midX, y: edited.midY))
    }
}
