import SwiftUI

// What the views use of macOS 14's SwiftUI, on macOS 13. Where the newer call only adds polish, older systems go without.

extension View {
    /// `onChange(of:initial:_:)` of macOS 14.
    func onChanged<Value: Equatable>(of value: Value, initial: Bool = false, _ action: @escaping (Value, Value) -> Void) -> some View {
        modifier(ChangeModifier(value: value, initial: initial, action: action))
    }

    func onChanged<Value: Equatable>(of value: Value, initial: Bool = false, _ action: @escaping () -> Void) -> some View {
        modifier(ChangeModifier(value: value, initial: initial) { _, _ in action() })
    }

    /// Fades between symbols where they can't morph.
    @ViewBuilder func replacesSymbol() -> some View {
        if #available(macOS 14, *) { contentTransition(.symbolEffect(.replace)) } else { contentTransition(.opacity) }
    }

    @ViewBuilder func pulsesSymbol(_ active: Bool) -> some View {
        if #available(macOS 14, *) { symbolEffect(.pulse, isActive: active) } else { self }
    }

    @ViewBuilder func bouncesSymbol(_ value: some Equatable) -> some View {
        if #available(macOS 14, *) { symbolEffect(.bounce, value: value) } else { self }
    }

    @ViewBuilder func hidesFocusEffect(_ hides: Bool = true) -> some View {
        if #available(macOS 14, *) { focusEffectDisabled(hides) } else { self }
    }

    @ViewBuilder func bouncesWhenScrollable() -> some View {
        if #available(macOS 13.3, *) { scrollBounceBehavior(.basedOnSize) } else { self }
    }

    @ViewBuilder func focusableControl(_ use: FocusUse) -> some View {
        if #available(macOS 14, *) {
            switch use {
            case .activate: focusable(interactions: .activate)
            case .edit: focusable(interactions: .edit)
            }
        } else {
            focusable()
        }
    }

    @ViewBuilder func keepsScrollTargets() -> some View {
        if #available(macOS 14, *) { scrollTargetLayout() } else { self }
    }

    /// Keeps where a scroll view is scrolled to in `position`. macOS 13 starts at the top each time.
    @ViewBuilder func keepsScrollPosition(_ position: Binding<String?>) -> some View {
        if #available(macOS 14, *) { scrollPosition(id: position, anchor: .top) } else { self }
    }

    /// Draws this through `effect`, which gets its frame in `space` without the effect.
    func frameEffect<Result: View>(in space: CoordinateSpace = .global,
                                   @ViewBuilder _ effect: @escaping (AnyView, CGRect) -> Result) -> some View {
        modifier(FrameEffect(space: space, effect: effect))
    }
}

enum FocusUse {
    case activate, edit
}

private struct ChangeModifier<Value: Equatable>: ViewModifier {
    /// The action of the newest body: macOS 13 calls the one from before the change, with the values it captured then.
    @MainActor private final class Latest {
        var action: ((Value, Value) -> Void)?
    }

    let value: Value
    let initial: Bool
    let action: (Value, Value) -> Void
    @State private var latest = Latest()

    func body(content: Content) -> some View {
        latest.action = action
        return content
            .onChange(of: value) { [value, latest] new in latest.action?(value, new) }
            .onAppear { if initial { action(value, value) } }
    }
}

private struct FrameEffect<Result: View>: ViewModifier {
    let space: CoordinateSpace
    let effect: (AnyView, CGRect) -> Result
    @State private var frame = CGRect.zero

    func body(content: Content) -> some View {
        effect(AnyView(content), frame).background {
            SwiftUI.GeometryReader { geometry in
                let measured = geometry.frame(in: space)
                Color.clear.onAppear { frame = measured }.onChange(of: measured) { frame = $0 }
            }
        }
    }
}

struct ContentUnavailableView: View {
    let title: String
    let systemImage: String
    var description: Text?

    init(_ title: String, systemImage: String, description: Text? = nil) {
        self.title = title
        self.systemImage = systemImage
        self.description = description
    }

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: systemImage).font(.system(size: 36)).foregroundStyle(.secondary)
            Text(title).font(.title2.bold())
            description?.font(.callout).foregroundStyle(.secondary).multilineTextAlignment(.center)
        }
        .padding()
    }
}

/// `withAnimation` with a completion. macOS 13 can't tell when an animation ends, so it completes after `settles` seconds.
@MainActor func withAnimation(_ animation: Animation?, settles: Double, _ body: () -> Void, completion: @escaping @MainActor () -> Void) {
    if #available(macOS 14, *) {
        SwiftUI.withAnimation(animation ?? .linear(duration: 0), completionCriteria: .logicallyComplete, body) {
            MainActor.assumeIsolated { completion() }
        }
    } else {
        SwiftUI.withAnimation(animation, body)
        Task { @MainActor in
            if animation != nil { try? await Task.sleep(for: .seconds(settles)) }
            completion()
        }
    }
}
