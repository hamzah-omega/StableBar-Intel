# Changes to swift-perception 2.0.9

From https://github.com/pointfreeco/swift-perception, under its MIT license (`LICENSE`).

- `Package.swift` leaves out the tests and the IssueReporting package.
- `IssueReporting.swift` prints an untracked access, with the call stack, instead.
- `STABLEBAR_FORCE_PERCEPTION=1` in the environment uses the back-port on macOS 14 and later too, so what macOS 13 runs
  can be tested on a newer macOS.
- `SwiftUI/BodyTracking.swift` is new: it tracks a view's body in that view, and bindings as they're made.
- `Bindable`'s bindings read their value as they're made, for the same reason.
- `PerceptionRegistrar` has no overloads for `Observable` subjects: they skipped `STABLEBAR_FORCE_PERCEPTION` where the
  code targets macOS 14, as tests do.
