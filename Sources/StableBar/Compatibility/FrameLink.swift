import AppKit
import CoreVideo

/// Calls back on the main thread for every frame a screen shows, until it's invalidated: a `CADisplayLink`, which macOS 13
/// doesn't have, or else a `CVDisplayLink`.
@MainActor final class FrameLink: NSObject {
    private let onFrame: @MainActor () -> Void
    private var stop: (() -> Void)?

    init(screen: NSScreen?, onFrame: @escaping @MainActor () -> Void) {
        self.onFrame = onFrame
        super.init()
        if #available(macOS 14, *), !Fallbacks.forced, let screen = screen ?? NSScreen.main {
            let link = screen.displayLink(target: self, selector: #selector(frame))
            link.add(to: .main, forMode: .common)
            stop = { link.invalidate() }
        } else {
            var link: CVDisplayLink?
            CVDisplayLinkCreateWithActiveCGDisplays(&link)
            guard let link else { return }
            if let number = screen?.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber {
                CVDisplayLinkSetCurrentCGDisplay(link, number.uint32Value)
            }
            CVDisplayLinkSetOutputHandler(link) { [weak self] _, _, _, _, _ in
                DispatchQueue.main.async { MainActor.assumeIsolated { self?.frame() } }
                return kCVReturnSuccess
            }
            CVDisplayLinkStart(link)
            stop = { CVDisplayLinkStop(link) }
        }
    }

    @objc private func frame() {
        if stop != nil { onFrame() }
    }

    func invalidate() {
        stop?()
        stop = nil
    }
}
