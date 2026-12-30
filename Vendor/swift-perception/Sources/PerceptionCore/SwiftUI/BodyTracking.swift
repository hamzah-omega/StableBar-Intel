#if canImport(SwiftUI)
  public import SwiftUI

  /// Tracks what a view's own body reads, and updates that view when it changes, as Observation does on macOS 14.
  ///
  /// `WithPerceptionTracking` runs its content in a view inside the one it's written in, and runs it again alone. What
  /// it captured of the outer view's `@State` is then out of date when that changed too.
  ///
  ///     @BodyTracking private var tracked
  ///     var body: some View { tracked { … } }
  @propertyWrapper
  public struct BodyTracking: DynamicProperty, Equatable {
    @State private var changes = 0

    public init() {}

    public var wrappedValue: BodyTracking { self }

    public func callAsFunction<Content: View>(@ViewBuilder _ content: () -> Content) -> Content {
      if #available(macOS 14, *), !isObservationBeta { return content() }
      _ = changes
      return withPerceptionTracking(content, onChange: { changes &+= 1 })
    }

    public static func == (lhs: BodyTracking, rhs: BodyTracking) -> Bool { true }
  }

  /// Reads what a binding reads as it's made, so that the view that makes it updates with it. The control that gets the
  /// binding reads it untracked.
  extension Binding {
    @MainActor public init(
      reading get: @escaping @MainActor () -> Value, set: @escaping @MainActor (Value) -> Void
    ) {
      if #available(macOS 14, *), !isObservationBeta {} else { _ = get() }
      self.init(get: { MainActor.assumeIsolated { UncheckedBox(get()) }.value },
                set: { value in let box = UncheckedBox(value); MainActor.assumeIsolated { set(box.value) } })
    }
  }

  private struct UncheckedBox<Value>: @unchecked Sendable {
    let value: Value
    init(_ value: Value) { self.value = value }
  }
#endif
