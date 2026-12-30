import SwiftUI

/// Symbols macOS 13 doesn't have, and the closest it does.
private let olderSymbols = [
    "accessibility": "figure.arms.open",
    "battery.0percent": "battery.0", "battery.25percent": "battery.25", "battery.50percent": "battery.50",
    "battery.75percent": "battery.75", "battery.100percent": "battery.100", "battery.100percent.bolt": "battery.100.bolt",
    "cup.and.heat.waves.fill": "cup.and.saucer.fill", "flask": "testtube.2",
    "gauge.with.dots.needle.33percent": "gauge.low", "gauge.with.dots.needle.50percent": "gauge.medium",
    "gauge.with.dots.needle.67percent": "gauge.high", "headset": "headphones", "macbook": "laptopcomputer",
    "microphone": "mic", "microphone.fill": "mic.fill", "microphone.slash": "mic.slash", "microphone.slash.fill": "mic.slash.fill",
    "photo.badge.arrow.down": "photo",
    "inset.filled.lefthalf.rectangle": "rectangle.lefthalf.inset.filled",
    "inset.filled.righthalf.rectangle": "rectangle.righthalf.inset.filled",
    "inset.filled.tophalf.rectangle": "rectangle.tophalf.inset.filled",
    "inset.filled.bottomhalf.rectangle": "rectangle.bottomhalf.inset.filled",
    "inset.filled.topleft.rectangle": "rectangle.inset.topleft.filled",
    "inset.filled.topright.rectangle": "rectangle.inset.topright.filled",
    "inset.filled.bottomleft.rectangle": "rectangle.inset.bottomleft.filled",
    "inset.filled.bottomright.rectangle": "rectangle.inset.bottomright.filled",
    "inset.filled.lefthalf.righthalf.rectangle": "rectangle.split.2x1", "inset.filled.righthalf.lefthalf.rectangle": "rectangle.split.2x1",
    "inset.filled.tophalf.bottomhalf.rectangle": "rectangle.split.1x2", "inset.filled.bottomhalf.tophalf.rectangle": "rectangle.split.1x2",
    "inset.filled.lefthalf.topright.bottomright.rectangle": "rectangle.split.2x2",
    "inset.filled.topleft.bottomleft.righthalf.rectangle": "rectangle.split.2x2",
    "inset.filled.tophalf.bottomleft.bottomright.rectangle": "rectangle.split.2x2",
    "inset.filled.topleft.topright.bottomhalf.rectangle": "rectangle.split.2x2",
    "inset.filled.topleft.topright.bottomleft.bottomright.rectangle": "rectangle.split.2x2",
]

/// `name`, or what stands in for it where the system doesn't have it.
func symbolName(_ name: String) -> String {
    guard let older = olderSymbols[name] else { return name }
    if !Fallbacks.forced, NSImage(systemSymbolName: name, accessibilityDescription: nil) != nil { return name }
    return older
}

extension Image {
    /// Stands in for SwiftUI's own in this module, so that names from themes, widgets and the Store draw too.
    init(systemName: String) { self.init(systemName: symbolName(systemName), variableValue: nil) }
}
