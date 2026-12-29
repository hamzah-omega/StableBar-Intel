import Perception
import SwiftUI

// macOS 13 has no Observation, so models are `@Perceptible` and what draws them runs in `Tracked`. SwiftUI
// calls the closures of these containers after the body that made them, out of its tracking. In this module these stand
// in for SwiftUI's own of the same name, and track what their closures read.

/// `WithPerceptionTracking` for views alone: with its overloads for other kinds of content, long bodies take the compiler
/// too long.
struct Tracked<Content: View>: View {
    private let content: () -> Content

    init(@ViewBuilder _ content: @escaping () -> Content) { self.content = content }

    var body: some View { WithPerceptionTracking { content() } }
}

struct ForEach<Data: RandomAccessCollection, ID: Hashable, Content: View>: View {
    private let data: Data
    private let id: KeyPath<Data.Element, ID>
    private let content: (Data.Element) -> Content

    init(_ data: Data, id: KeyPath<Data.Element, ID>, @ViewBuilder content: @escaping (Data.Element) -> Content) {
        self.data = data
        self.id = id
        self.content = content
    }

    var body: some View {
        SwiftUI.ForEach(data, id: id) { element in Tracked { content(element) } }
    }
}

extension ForEach where Data.Element: Identifiable, ID == Data.Element.ID {
    init(_ data: Data, @ViewBuilder content: @escaping (Data.Element) -> Content) {
        self.init(data, id: \.id, content: content)
    }
}

extension ForEach where Data == Range<Int>, ID == Int {
    init(_ data: Range<Int>, @ViewBuilder content: @escaping (Int) -> Content) {
        self.init(data, id: \.self, content: content)
    }
}

struct GeometryReader<Content: View>: View {
    @ViewBuilder let content: (GeometryProxy) -> Content

    var body: some View {
        SwiftUI.GeometryReader { proxy in Tracked { content(proxy) } }
    }
}

struct ScrollViewReader<Content: View>: View {
    @ViewBuilder let content: (ScrollViewProxy) -> Content

    var body: some View {
        SwiftUI.ScrollViewReader { proxy in Tracked { content(proxy) } }
    }
}

struct TimelineView<Schedule: TimelineSchedule, Content: View>: View {
    private let schedule: Schedule
    private let content: (TimelineViewDefaultContext) -> Content

    init(_ schedule: Schedule, @ViewBuilder content: @escaping (TimelineViewDefaultContext) -> Content) {
        self.schedule = schedule
        self.content = content
    }

    var body: some View {
        SwiftUI.TimelineView(schedule) { context in Tracked { content(context) } }
    }
}
