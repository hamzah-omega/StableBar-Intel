import AppKit
import Perception
import SwiftUI
import Testing
@testable import StableBar

@MainActor @Perceptible private final class ClickProbe {
    var clicks = 0
}

/// Focus must leave clicks to the controls it's on, which `focusable` alone doesn't before macOS 14.
@Test(arguments: ["switch", "checkbox", "tile"]) @MainActor
func focusableControlsTakeClicks(control: String) async throws {
    let probe = ClickProbe()
    let appearance = WidgetAppearance(WidgetStyle(), defaults: WidgetStyle())
    let view: AnyView = switch control {
    case "switch": AnyView(PhysicalSwitch(isOn: false, label: "Switch", appearance: appearance) { _ in probe.clicks += 1 })
    case "checkbox": AnyView(PhysicalCheckbox(title: "Checkbox", isOn: false, appearance: appearance) { _ in probe.clicks += 1 })
    default: AnyView(SetupTile(selected: false, focusChanged: { _ in }) { probe.clicks += 1 } label: { Text("Tile").padding() })
    }
    let host = NSHostingView(rootView: view.frame(width: 100, height: 60))
    _ = NSApplication.shared
    let window = NSWindow(contentRect: CGRect(x: 0, y: 0, width: 100, height: 60), styleMask: [.borderless], backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false
    window.alphaValue = 0
    window.contentView = host
    window.orderFrontRegardless()
    defer { window.close() }
    func poll(_ condition: () -> Bool) async throws -> Bool {
        for _ in 0..<100 {
            host.layoutSubtreeIfNeeded()
            if condition() { return true }
            try await Task.sleep(for: .milliseconds(10))
        }
        return false
    }
    try #require(try await poll { window.isVisible && host.hitTest(CGPoint(x: 50, y: 30)) != nil })
    for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
        window.sendEvent(try #require(NSEvent.mouseEvent(with: type, location: CGPoint(x: 50, y: 30), modifierFlags: [], timestamp: 0,
            windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1)))
    }
    #expect(try await poll { probe.clicks == 1 })
}
