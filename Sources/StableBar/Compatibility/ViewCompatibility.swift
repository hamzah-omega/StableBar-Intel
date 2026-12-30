import SwiftUI

// What the views use of macOS 14's SwiftUI, on macOS 13. Where the newer call only adds polish, older systems go without.

enum Fallbacks {
    /// Runs what macOS 13 gets on a newer system too, to test it there.
    static let forced = ProcessInfo.processInfo.environment["STABLEBAR_FORCE_PERCEPTION"] == "1"
}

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
        if #available(macOS 14, *), !Fallbacks.forced { contentTransition(.symbolEffect(.replace)) } else { contentTransition(.opacity) }
    }

    @ViewBuilder func pulsesSymbol(_ active: Bool) -> some View {
        if #available(macOS 14, *), !Fallbacks.forced { symbolEffect(.pulse, isActive: active) } else { self }
    }

    @ViewBuilder func bouncesSymbol(_ value: some Equatable) -> some View {
        if #available(macOS 14, *), !Fallbacks.forced { symbolEffect(.bounce, value: value) } else { self }
    }

    @ViewBuilder func hidesFocusEffect(_ hides: Bool = true) -> some View {
        if #available(macOS 14, *), !Fallbacks.forced { focusEffectDisabled(hides) } else { self }
    }

    @ViewBuilder func bouncesWhenScrollable() -> some View {
        if #available(macOS 13.3, *), !Fallbacks.forced { scrollBounceBehavior(.basedOnSize) } else { self }
    }

    @ViewBuilder func focusableControl(_ use: FocusUse) -> some View {
        if #available(macOS 14, *), !Fallbacks.forced {
            switch use {
            case .activate: focusable(interactions: .activate)
            case .edit: focusable(interactions: .edit)
            }
        } else {
            // macOS 13 focuses controls whether or not Keyboard navigation is on, and the first as a window opens.
            focusableBehind(use == .edit || NSApp.isFullKeyboardAccessEnabled)
        }
    }

    /// `focusable(_:)` for a view that takes clicks.
    @ViewBuilder func focusableControl(when enabled: Bool = true) -> some View {
        if #available(macOS 14, *), !Fallbacks.forced { focusable(enabled) } else { focusableBehind(enabled) }
    }

    /// `focusable(false)` for a view that takes clicks.
    @ViewBuilder func leavesFocus() -> some View {
        if #available(macOS 14, *), !Fallbacks.forced { focusable(false) } else { self }
    }

    /// Without interactions to choose from, `focusable` takes the clicks and drags of the view it's on, even when it's
    /// off. Behind the view it takes only the keyboard, and a `focused` on the view still follows it.
    private func focusableBehind(_ enabled: Bool) -> some View {
        background { if enabled { Color.clear.focusable().allowsHitTesting(false).accessibilityHidden(true) } }
    }

    @ViewBuilder func keepsScrollTargets() -> some View {
        if #available(macOS 14, *), !Fallbacks.forced { scrollTargetLayout() } else { self }
    }

    /// Keeps where a scroll view is scrolled to in `position`. macOS 13 starts at the top each time.
    @ViewBuilder func keepsScrollPosition(_ position: Binding<String?>) -> some View {
        if #available(macOS 14, *), !Fallbacks.forced { scrollPosition(id: position, anchor: .top) } else { self }
    }

    @ViewBuilder func groupsGeometry() -> some View {
        if #available(macOS 14, *), !Fallbacks.forced { geometryGroup() } else { self }
    }

    /// Calls `action` with the part of this view its scroll view shows, as it scrolls or resizes.
    @ViewBuilder func onScrolledBounds(_ action: @escaping @MainActor (CGRect) -> Void) -> some View {
        if #available(macOS 14, *), !Fallbacks.forced {
            onGeometryChange(for: CGRect.self) { $0.bounds(of: .scrollView) ?? .zero } action: { action($0) }
        } else {
            background(ScrolledBounds(action: action))
        }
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
    if #available(macOS 14, *), !Fallbacks.forced {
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

extension AccessibilityTraits {
    static var toggle: AccessibilityTraits {
        if #available(macOS 14, *) { .isToggle } else { .isButton }
    }
}

@MainActor func announceToVoiceOver(_ message: String) {
    NSAccessibility.post(element: NSApp.keyWindow ?? NSApp as Any, notification: .announcementRequested,
                         userInfo: [.announcement: message, .priority: NSAccessibilityPriorityLevel.high.rawValue])
}

private struct ScrolledBounds: NSViewRepresentable {
    let action: @MainActor (CGRect) -> Void

    func makeNSView(context: Context) -> ScrolledBoundsView { ScrolledBoundsView() }

    func updateNSView(_ view: ScrolledBoundsView, context: Context) { view.action = action }
}

private final class ScrolledBoundsView: NSView {
    var action: (@MainActor (CGRect) -> Void)?
    private var last: CGRect?

    override var isFlipped: Bool { true }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        NotificationCenter.default.removeObserver(self)
        guard window != nil, let clip = enclosingScrollView?.contentView else { return }
        clip.postsBoundsChangedNotifications = true
        clip.postsFrameChangedNotifications = true
        for name in [NSView.boundsDidChangeNotification, NSView.frameDidChangeNotification] {
            NotificationCenter.default.addObserver(self, selector: #selector(report), name: name, object: clip)
        }
        report()
    }

    override func setFrameSize(_ size: NSSize) {
        super.setFrameSize(size)
        report()
    }

    @objc private func report() {
        guard let clip = enclosingScrollView?.contentView else { return }
        let bounds = convert(clip.bounds, from: clip)
        guard bounds != last else { return }
        last = bounds
        // Laying out may be what moved it, when views can't change.
        DispatchQueue.main.async { [weak self] in self?.action?(bounds) }
    }
}
