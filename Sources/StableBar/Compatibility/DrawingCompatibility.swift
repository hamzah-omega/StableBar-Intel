import AppKit
import ScreenCaptureKit
import SwiftUI

/// A color's components where it draws, as macOS 14's `Color.Resolved`.
struct ResolvedColor: Hashable, Sendable {
    let red, green, blue, opacity: Double

    var linearRed: Double { Self.linear(red) }
    var linearGreen: Double { Self.linear(green) }
    var linearBlue: Double { Self.linear(blue) }
    var cgColor: CGColor { CGColor(colorSpace: CGColorSpace(name: CGColorSpace.extendedSRGB)!, components: [red, green, blue, opacity])! }

    private static func linear(_ value: Double) -> Double {
        let size = abs(value), linear = size <= 0.04045 ? size / 12.92 : pow((size + 0.055) / 1.055, 2.4)
        return value < 0 ? -linear : linear
    }
}

extension Color {
    func resolved(in environment: EnvironmentValues) -> ResolvedColor {
        if #available(macOS 14, *), !Fallbacks.forced {
            let color = resolve(in: environment)
            return ResolvedColor(red: Double(color.red), green: Double(color.green), blue: Double(color.blue), opacity: Double(color.opacity))
        }
        let dark = environment.colorScheme == .dark, contrast = environment.colorSchemeContrast == .increased
        let name: NSAppearance.Name = contrast ? (dark ? .accessibilityHighContrastDarkAqua : .accessibilityHighContrastAqua) : (dark ? .darkAqua : .aqua)
        var color: NSColor?
        (NSAppearance(named: name) ?? .currentDrawing()).performAsCurrentDrawingAppearance {
            color = NSColor(self).usingColorSpace(.extendedSRGB)
        }
        guard let color else { return ResolvedColor(red: 0, green: 0, blue: 0, opacity: 0) }
        return ResolvedColor(red: color.redComponent, green: color.greenComponent, blue: color.blueComponent, opacity: color.alphaComponent)
    }
}

extension Path {
    func joined(with other: Path) -> Path { Path(cgPath.union(other.cgPath)) }
}

/// A Bézier easing curve from 0 to 1, as macOS 14's `UnitCurve`.
struct UnitCurve: Sendable {
    let start: CGPoint
    let end: CGPoint

    static let easeInOut = UnitCurve(start: CGPoint(x: 0.42, y: 0), end: CGPoint(x: 0.58, y: 1))

    static func bezier(startControlPoint: UnitPoint, endControlPoint: UnitPoint) -> UnitCurve {
        UnitCurve(start: CGPoint(x: startControlPoint.x, y: startControlPoint.y), end: CGPoint(x: endControlPoint.x, y: endControlPoint.y))
    }

    func value(at progress: Double) -> Double {
        guard progress > 0 else { return 0 }
        guard progress < 1 else { return 1 }
        // The curve's x only grows, so halving finds where it's at `progress`.
        var low = 0.0, high = 1.0
        for _ in 0..<30 {
            let middle = (low + high) / 2
            if Self.point(middle, start.x, end.x) < progress { low = middle } else { high = middle }
        }
        return Self.point((low + high) / 2, start.y, end.y)
    }

    private static func point(_ t: Double, _ first: Double, _ second: Double) -> Double {
        let rest = 1 - t
        return 3 * rest * rest * t * first + 3 * rest * t * t * second + t * t * t
    }
}

/// Where a spring from 0 to its target is over time, as macOS 14's `Spring`.
struct MotionSpring: Sendable {
    let duration: Double
    let bounce: Double

    func value(target: Double, time: Double) -> Double {
        let speed = 2 * .pi / duration, damping = 1 - bounce, decay = exp(-damping * speed * time)
        guard damping < 1 else { return target * (1 - decay * (1 + speed * time)) }
        let swing = speed * (1 - damping * damping).squareRoot()
        return target * (1 - decay * (cos(swing * time) + damping * speed / swing * sin(swing * time)))
    }
}

extension CASpringAnimation {
    /// `init(perceptualDuration:bounce:)` of macOS 14.
    static func perceptual(duration: Double, bounce: Double) -> CASpringAnimation {
        if #available(macOS 14, *), !Fallbacks.forced { return CASpringAnimation(perceptualDuration: duration, bounce: bounce) }
        let animation = CASpringAnimation(), speed = 2 * .pi / max(duration, 0.01)
        animation.mass = 1
        animation.stiffness = speed * speed
        animation.damping = 2 * speed * (1 - bounce)
        return animation
    }
}

extension SCContentFilter {
    /// Pixels per point of what it captures.
    @MainActor var scale: CGFloat {
        if #available(macOS 14, *), !Fallbacks.forced { return CGFloat(pointPixelScale) }
        return NSScreen.main?.backingScaleFactor ?? 2
    }
}

@MainActor func captureImage(of window: SCWindow, filter: SCContentFilter, configuration: SCStreamConfiguration) async -> CGImage? {
    if #available(macOS 14, *), !Fallbacks.forced {
        return try? await SCScreenshotManager.captureImage(contentFilter: filter, configuration: configuration)
    }
    let id = window.windowID
    return try? await BlockingWork.run {
        CGWindowListCreateImage(.null, .optionIncludingWindow, id, [.boundsIgnoreFraming, .bestResolution])
    }
}
