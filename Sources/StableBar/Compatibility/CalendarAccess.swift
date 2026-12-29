import EventKit

// macOS 14 split access to calendars into full and write-only. Full access is what macOS 13 calls authorized, with the same
// raw value.
extension EKAuthorizationStatus {
    static let allowed = EKAuthorizationStatus(rawValue: 3)!
    static let addsOnly = EKAuthorizationStatus(rawValue: 4)!
}

extension EKEventStore {
    func requestCalendarAccess(completion: @escaping @Sendable (Bool, (any Error)?) -> Void) {
        if #available(macOS 14, *), !Fallbacks.forced {
            requestFullAccessToEvents(completion: completion)
        } else {
            requestAccess(to: .event, completion: completion)
        }
    }

    func requestCalendarAccess() async throws -> Bool {
        try await withCheckedThrowingContinuation { continuation in
            requestCalendarAccess { allowed, error in
                if let error { continuation.resume(throwing: error) } else { continuation.resume(returning: allowed) }
            }
        }
    }
}
